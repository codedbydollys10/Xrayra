"""
FastAPI backend for Xrayra.

This file is the clean GitHub version of the final MIMIC-CXR inference backend.
It accepts one uploaded chest X-ray image, preprocesses it, generates a
radiology-style report using CvT-21 + DistilGPT2, and returns Grad-CAM heatmap
output as base64.

Important:
- Do not commit the MIMIC-CXR dataset or large model checkpoints to GitHub.
- Set local paths in .env or environment variables before running.
"""

from __future__ import annotations

import base64
import io
import os
import sys
from pathlib import Path
from typing import List, Optional

import cv2
import numpy as np
import torch
import torch.nn.functional as F
import torchvision.transforms as transforms
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from PIL import Image, UnidentifiedImageError

try:
    from dotenv import load_dotenv
    load_dotenv(Path(__file__).resolve().parent / ".env")
except Exception:
    pass


# ---------------------------------------------------------------------------
# Configuration
# ---------------------------------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent

# The original/research model source must contain cvt2distilgpt2_mimic_cxr_chen.py.
MODEL_SRC_DIR = Path(
    os.getenv("MODEL_SRC_DIR", BASE_DIR / "cvt2distilgpt2")
).resolve()

DATASET_DIR = os.getenv(
    "DATASET_DIR",
    str(MODEL_SRC_DIR / "dataset"),
)

CKPT_ZOO_DIR = os.getenv(
    "CKPT_ZOO_DIR",
    str(MODEL_SRC_DIR / "checkpoints"),
)

CHECKPOINT_PATH = os.getenv(
    "CHECKPOINT_PATH",
    str(
        MODEL_SRC_DIR
        / "data"
        / "mimic_cxr_jpg_chen"
        / "cvt_21_to_distilgpt2"
        / "epoch=8-val_chen_cider=0.425092.ckpt"
    ),
)

NUM_BEAMS = int(os.getenv("NUM_BEAMS", "3"))
DECODER_MAX_LEN = int(os.getenv("DECODER_MAX_LEN", "160"))

if str(MODEL_SRC_DIR) not in sys.path:
    sys.path.insert(0, str(MODEL_SRC_DIR))

CvT2DistilGPT2MIMICXRChen = None
model_import_error = None
try:
    from cvt2distilgpt2_mimic_cxr_chen import CvT2DistilGPT2MIMICXRChen
except ImportError as exc:
    model_import_error = str(exc)
    print("Model source import failed:", model_import_error)


device = torch.device("cuda" if torch.cuda.is_available() else "cpu")


# ---------------------------------------------------------------------------
# FastAPI app
# ---------------------------------------------------------------------------

app = FastAPI(
    title="Xrayra Report Generation API",
    description="CvT-21 + DistilGPT2 backend for chest X-ray report generation.",
    version="1.0.0",
)

allowed_origins = os.getenv("ALLOWED_ORIGINS", "*").split(",")

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ---------------------------------------------------------------------------
# Image preprocessing
# ---------------------------------------------------------------------------

image_transform = transforms.Compose(
    [
        transforms.Resize(448),
        transforms.CenterCrop((384, 384)),
        transforms.ToTensor(),
        transforms.Normalize(
            mean=[0.485, 0.456, 0.406],
            std=[0.229, 0.224, 0.225],
        ),
    ]
)

MAX_UPLOAD_BYTES = 20 * 1024 * 1024
MAX_IMAGE_PIXELS = 40_000_000
MIN_IMAGE_DIMENSION = 256


# ---------------------------------------------------------------------------
# Model loading
# ---------------------------------------------------------------------------

def load_model() -> CvT2DistilGPT2MIMICXRChen:
    """Load the CvT-21 + DistilGPT2 model and checkpoint."""
    print("Loading model on:", device)
    print("Model source:", MODEL_SRC_DIR)
    print("Checkpoint:", CHECKPOINT_PATH)

    model = CvT2DistilGPT2MIMICXRChen(
        warm_start_modules=False,
        exp_dir_trial=os.getenv("EXP_DIR_TRIAL", "/tmp/chestx_api_infer"),
        dataset_dir=DATASET_DIR,
        ckpt_zoo_dir=CKPT_ZOO_DIR,
        mbatch_size=1,
        encoder_lr=1e-4,
        decoder_lr=1e-4,
        decoder_max_len=DECODER_MAX_LEN,
        num_test_beams=NUM_BEAMS,
    )

    checkpoint = torch.load(CHECKPOINT_PATH, map_location=device)
    state_dict = checkpoint["state_dict"] if "state_dict" in checkpoint else checkpoint

    missing, unexpected = model.load_state_dict(state_dict, strict=False)
    print("Missing keys:", len(missing))
    print("Unexpected keys:", len(unexpected))

    model.to(device)
    model.eval()
    print("Model loaded successfully.")

    return model


def get_model_configuration_errors() -> List[str]:
    errors = []
    model_source = MODEL_SRC_DIR / "cvt2distilgpt2_mimic_cxr_chen.py"
    required_files = [
        (model_source, "CvT2DistilGPT2 model source"),
        (
            Path(CKPT_ZOO_DIR) / "distilgpt2" / "config.json",
            "local DistilGPT2 config",
        ),
        (
            Path(CKPT_ZOO_DIR) / "distilgpt2" / "vocab.json",
            "local DistilGPT2 tokenizer vocabulary",
        ),
        (
            Path(CKPT_ZOO_DIR) / "distilgpt2" / "merges.txt",
            "local DistilGPT2 tokenizer merges",
        ),
        (Path(CHECKPOINT_PATH), "MIMIC-CXR model checkpoint"),
    ]

    for path, description in required_files:
        if not path.is_file():
            errors.append(f"{description} not found: {path}")

    if model_import_error:
        errors.append(f"Model import failed: {model_import_error}")

    return errors


model = None
model_load_error = None
model_configuration_errors = get_model_configuration_errors()

if not model_configuration_errors and CvT2DistilGPT2MIMICXRChen is not None:
    try:
        model = load_model()
    except Exception as exc:
        model_load_error = str(exc)
        print("Model checkpoint could not be loaded:", model_load_error)
else:
    model_load_error = "; ".join(model_configuration_errors)
    print("AI model is not ready:", model_load_error)


# ---------------------------------------------------------------------------
# Text post-processing
# ---------------------------------------------------------------------------

def clean_report_text(text: str) -> str:
    """Clean repeated section prefixes and normalize spacing."""
    text = " ".join((text or "").strip().split())

    lowered = text.lower()
    if lowered.startswith("findings"):
        text = text[len("findings"):].strip().lstrip(":").strip()

    lowered = text.lower()
    if lowered.startswith("impression"):
        text = text[len("impression"):].strip().lstrip(":").strip()

    if text:
        text = text[0].upper() + text[1:]

    return text


def remove_incomplete_final_sentence(report: str) -> str:
    """Remove trailing incomplete text when the report does not end with a period."""
    report = (report or "").strip()

    if not report or report.endswith("."):
        return report

    last_period_index = report.rfind(".")
    if last_period_index == -1:
        return report

    return report[: last_period_index + 1].strip()


def split_report_into_sentences(report: str) -> List[str]:
    """Simple sentence splitter based on periods."""
    if not report:
        return []

    sentences: List[str] = []
    current = ""

    for char in report:
        current += char
        if char == ".":
            sentence = current.strip()
            if sentence:
                sentences.append(sentence)
            current = ""

    if current.strip():
        sentences.append(current.strip())

    return sentences


def generate_highlights(report: str) -> List[str]:
    """Extract clinically relevant sentences from the generated report."""
    sentences = split_report_into_sentences(report)

    if not sentences:
        return ["No clear clinical highlights were generated."]

    priority_keywords = [
        "pneumonia",
        "consolidation",
        "opacity",
        "opacities",
        "effusion",
        "pleural",
        "pneumothorax",
        "atelectasis",
        "edema",
        "vascular congestion",
        "vascular",
        "congestion",
        "cardiac silhouette",
        "cardiomegaly",
        "enlargement",
        "aorta",
        "pacemaker",
        "pacer",
        "fracture",
        "nodule",
        "mass",
        "infection",
        "catheter",
        "tube",
        "line",
        "port",
        "sheath",
    ]

    negative_keywords = [
        "no evidence",
        "no focal",
        "no pleural",
        "no pneumothorax",
        "no acute",
        "without",
        "clear",
    ]

    highlights = []
    for sentence in sentences:
        lower_sentence = sentence.lower()
        if any(keyword in lower_sentence for keyword in priority_keywords):
            highlights.append(sentence)

    if not highlights:
        for sentence in sentences:
            lower_sentence = sentence.lower()
            if any(keyword in lower_sentence for keyword in negative_keywords):
                highlights.append(sentence)

    if not highlights:
        highlights = sentences[:2]

    return highlights[:4]


# ---------------------------------------------------------------------------
# Grad-CAM heatmap
# ---------------------------------------------------------------------------

def make_heatmap(
    image: Image.Image,
    input_tensor: torch.Tensor,
    output_ids: Optional[torch.Tensor] = None,
    raw_report: Optional[str] = None,
) -> str:
    """Generate Grad-CAM heatmap overlay and return it as base64 PNG."""
    raw_report = (raw_report or "").lower()

    if output_ids is None:
        with torch.no_grad():
            output_ids = model.generate(num_beams=NUM_BEAMS, images=input_tensor)

    target_layers = [
        model.encoder.cvt.stage2.blocks[-1].attn.conv_proj_v[0],
        model.encoder.cvt.stage2.blocks[-2].attn.conv_proj_v[0],
        model.encoder.cvt.stage2.blocks[-3].attn.conv_proj_v[0],
    ]

    clinical_keywords = [
        "pneumonia",
        "opacity",
        "opacities",
        "consolidation",
        "infiltrate",
        "infection",
        "atelectasis",
        "effusion",
        "effusions",
        "pleural",
        "pneumothorax",
        "edema",
        "vascular",
        "congestion",
        "cardiomegaly",
        "cardiac",
        "heart",
        "enlarged",
        "catheter",
        "tube",
        "line",
        "port",
        "sheath",
    ]

    cams = []

    for target_layer in target_layers:
        activations = None
        gradients = None

        def forward_hook(module, inp, out):
            nonlocal activations
            activations = out

        def backward_hook(module, grad_in, grad_out):
            nonlocal gradients
            gradients = grad_out[0]

        forward_handle = target_layer.register_forward_hook(forward_hook)
        backward_handle = target_layer.register_full_backward_hook(backward_hook)

        try:
            model.zero_grad(set_to_none=True)

            input_tensor_for_cam = input_tensor.clone().detach().requires_grad_(True)
            output_ids_for_cam = output_ids.detach().to(input_tensor_for_cam.device)

            if output_ids_for_cam.shape[1] < 2:
                raise ValueError("Generated sequence too short for Grad-CAM.")

            decoder_input_ids = output_ids_for_cam[:, :-1]
            target_token_ids = output_ids_for_cam[:, 1:]
            decoder_attention_mask = torch.ones_like(decoder_input_ids)

            logits = model(
                images=input_tensor_for_cam,
                decoder_input_ids=decoder_input_ids,
                decoder_attention_mask=decoder_attention_mask,
            )

            if isinstance(logits, dict):
                logits = logits["logits"]
            elif hasattr(logits, "logits"):
                logits = logits.logits

            token_scores = logits.gather(
                dim=-1,
                index=target_token_ids.unsqueeze(-1),
            ).squeeze(-1)

            token_ids_list = output_ids_for_cam[0].detach().cpu().tolist()
            selected_positions = set()

            for t in range(len(token_ids_list) - 1):
                prev_text = model.tokenizer.decode(
                    token_ids_list[: t + 1],
                    skip_special_tokens=True,
                ).lower()
                now_text = model.tokenizer.decode(
                    token_ids_list[: t + 2],
                    skip_special_tokens=True,
                ).lower()

                for keyword in clinical_keywords:
                    if keyword in now_text and keyword not in prev_text:
                        for k in range(
                            max(0, t - 2),
                            min(len(token_ids_list) - 1, t + 3),
                        ):
                            selected_positions.add(k)

            if selected_positions:
                selected_positions = sorted(
                    [p for p in selected_positions if p < token_scores.shape[1]]
                )
                selected_positions_tensor = torch.tensor(
                    selected_positions,
                    device=token_scores.device,
                    dtype=torch.long,
                )
                score = token_scores[0, selected_positions_tensor].mean()
            else:
                score = token_scores.mean()

            score.backward()

        except Exception as exc:
            print("Heatmap layer failed:", str(exc))
            continue

        finally:
            forward_handle.remove()
            backward_handle.remove()

        if activations is None or gradients is None:
            continue

        activations = activations[0]
        gradients = gradients[0]

        weights = gradients.mean(dim=(1, 2))
        cam = (weights[:, None, None] * activations).sum(dim=0)
        cam = torch.relu(cam)

        cam = cam - cam.min()
        cam = cam / (cam.max() + 1e-8)

        cam = F.interpolate(
            cam.unsqueeze(0).unsqueeze(0),
            size=(384, 384),
            mode="bilinear",
            align_corners=False,
        )

        cam = cam.squeeze().detach().cpu().numpy()
        cams.append(cam)

    if not cams:
        buffer = io.BytesIO()
        image.resize((384, 384)).save(buffer, format="PNG")
        return base64.b64encode(buffer.getvalue()).decode("utf-8")

    cam = np.mean(cams, axis=0)

    original_image = image.resize((384, 384)).convert("RGB")
    original_np = np.array(original_image).astype(np.float32) / 255.0

    h, w = cam.shape
    yy, xx = np.mgrid[0:h, 0:w]

    chest_mask = np.zeros((h, w), dtype=np.float32)
    chest_mask[int(h * 0.20):int(h * 0.88), int(w * 0.13):int(w * 0.87)] = 1.0

    ellipse = (
        ((xx - w * 0.50) / (w * 0.40)) ** 2
        + ((yy - h * 0.54) / (h * 0.39)) ** 2
        <= 1
    ).astype(np.float32)

    chest_mask *= ellipse

    heart_words = ["cardiomegaly", "cardiac", "heart", "enlarged"]
    lung_words = [
        "pneumonia",
        "opacity",
        "consolidation",
        "infiltrate",
        "infection",
        "atelectasis",
    ]
    effusion_words = ["effusion", "effusions", "pleural"]
    device_words = ["catheter", "tube", "line", "port", "sheath"]

    report_has_heart = any(word in raw_report for word in heart_words)
    report_has_lung = any(word in raw_report for word in lung_words)
    report_has_effusion = any(word in raw_report for word in effusion_words)
    report_has_device = any(word in raw_report for word in device_words)

    anatomical_mask = np.zeros((h, w), dtype=np.float32)

    if report_has_lung:
        anatomical_mask += (
            (((xx - w * 0.36) / (w * 0.18)) ** 2
            + ((yy - h * 0.48) / (h * 0.27)) ** 2)
            <= 1
        ).astype(np.float32)
        anatomical_mask += (
            (((xx - w * 0.64) / (w * 0.18)) ** 2
            + ((yy - h * 0.48) / (h * 0.27)) ** 2)
            <= 1
        ).astype(np.float32)

    if report_has_effusion:
        anatomical_mask += (
            (((xx - w * 0.36) / (w * 0.21)) ** 2
            + ((yy - h * 0.72) / (h * 0.16)) ** 2)
            <= 1
        ).astype(np.float32)
        anatomical_mask += (
            (((xx - w * 0.64) / (w * 0.21)) ** 2
            + ((yy - h * 0.72) / (h * 0.16)) ** 2)
            <= 1
        ).astype(np.float32)

    if report_has_heart:
        anatomical_mask += (
            (((xx - w * 0.52) / (w * 0.20)) ** 2
            + ((yy - h * 0.61) / (h * 0.20)) ** 2)
            <= 1
        ).astype(np.float32)

    if report_has_device:
        anatomical_mask += (
            (((xx - w * 0.47) / (w * 0.25)) ** 2
            + ((yy - h * 0.42) / (h * 0.28)) ** 2)
            <= 1
        ).astype(np.float32)

    if anatomical_mask.max() > 0:
        anatomical_mask = anatomical_mask / anatomical_mask.max()
        anatomical_mask = cv2.GaussianBlur(anatomical_mask, (41, 41), 0)
        anatomical_mask = anatomical_mask / (anatomical_mask.max() + 1e-8)
        cam = cam * chest_mask * (0.45 + 0.55 * anatomical_mask)
    else:
        cam = cam * chest_mask

    cam = cv2.GaussianBlur(cam, (31, 31), 0)

    high = np.percentile(cam, 99.5)
    cam = np.clip(cam / (high + 1e-8), 0, 1)
    cam[cam < 0.42] = 0.0

    binary = (cam > 0).astype(np.uint8)
    num_labels, labels, stats, _ = cv2.connectedComponentsWithStats(binary, connectivity=8)

    if num_labels > 1:
        components = []
        for label_id in range(1, num_labels):
            area = stats[label_id, cv2.CC_STAT_AREA]
            components.append((area, label_id))

        keep_n = (
            2
            if sum([report_has_heart, report_has_lung, report_has_effusion, report_has_device]) >= 2
            else 1
        )

        keep_mask = np.zeros_like(cam, dtype=np.float32)
        for _, label_id in sorted(components, reverse=True)[:keep_n]:
            keep_mask[labels == label_id] = 1.0

        cam = cam * keep_mask

    cam = cv2.GaussianBlur(cam, (25, 25), 0)
    cam = cam - cam.min()
    cam = cam / (cam.max() + 1e-8)

    heatmap = cv2.applyColorMap(np.uint8(255 * cam), cv2.COLORMAP_JET)
    heatmap = cv2.cvtColor(heatmap, cv2.COLOR_BGR2RGB).astype(np.float32) / 255.0

    alpha = 0.38
    overlay = (1 - alpha) * original_np + alpha * heatmap
    overlay = np.clip(overlay, 0, 1)

    pil_overlay = Image.fromarray((overlay * 255).astype(np.uint8))
    buffer = io.BytesIO()
    pil_overlay.save(buffer, format="PNG")

    return base64.b64encode(buffer.getvalue()).decode("utf-8")


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------

@app.get("/health")
def health():
    return {
        "status": "ok" if model is not None else "degraded",
        "ready": model is not None,
        "device": str(device),
        "checkpoint_loaded": model is not None,
        "model_loaded": model is not None,
        "model_load_error": model_load_error,
        "model_source_dir": str(MODEL_SRC_DIR),
    }


@app.post("/analyze")
async def analyze(file: UploadFile = File(...)):
    """Generate report and Grad-CAM heatmap for a single uploaded X-ray."""
    if model is None:
        raise HTTPException(
            status_code=503,
            detail=f"AI model is unavailable: {model_load_error}",
        )

    image_bytes = await file.read(MAX_UPLOAD_BYTES + 1)
    if not image_bytes:
        raise HTTPException(status_code=400, detail="Uploaded image is empty.")
    if len(image_bytes) > MAX_UPLOAD_BYTES:
        raise HTTPException(
            status_code=413,
            detail="Image exceeds the 20 MB upload limit.",
        )

    try:
        with Image.open(io.BytesIO(image_bytes)) as uploaded_image:
            image_format = uploaded_image.format
            width, height = uploaded_image.size
            uploaded_image.verify()
    except (UnidentifiedImageError, OSError, Image.DecompressionBombError) as error:
        raise HTTPException(
            status_code=400,
            detail=f"Image validation failed: file is not a readable image ({error}).",
        ) from error

    if image_format not in {"JPEG", "PNG"}:
        raise HTTPException(
            status_code=415,
            detail="Unsupported image format. Upload a JPG, JPEG, or PNG image.",
        )
    if width < MIN_IMAGE_DIMENSION or height < MIN_IMAGE_DIMENSION:
        raise HTTPException(
            status_code=400,
            detail=(
                f"Image is too small ({width}x{height}). "
                f"Both dimensions must be at least {MIN_IMAGE_DIMENSION} pixels."
            ),
        )
    if width * height > MAX_IMAGE_PIXELS:
        raise HTTPException(
            status_code=400,
            detail="Image dimensions exceed the 40-megapixel processing limit.",
        )

    try:
        image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        input_tensor = image_transform(image).unsqueeze(0).to(device)

        with torch.no_grad():
            output_ids = model.generate(num_beams=NUM_BEAMS, images=input_tensor)

        raw_report = model.tokenizer.decode(
            output_ids[0],
            skip_special_tokens=True,
        ).strip()

        generated_report = clean_report_text(raw_report)
        generated_report = remove_incomplete_final_sentence(generated_report)

        if not generated_report:
            generated_report = "No clear radiology report was generated for this image."

        findings = split_report_into_sentences(generated_report) or [generated_report]
        highlights = generate_highlights(generated_report)

        heatmap_base64 = make_heatmap(
            image=image,
            input_tensor=input_tensor,
            output_ids=output_ids,
            raw_report=raw_report,
        )

        return {
            "diagnosis": "Generated Radiology Report",
            "report": generated_report,
            "findings": findings,
            "highlights": highlights,
            "heatmap": heatmap_base64,
            "raw_report": raw_report,
        }

    except HTTPException:
        raise
    except Exception as error:
        print("Inference failed:", str(error))
        raise HTTPException(
            status_code=500,
            detail=f"Image inference failed: {error}",
        ) from error
