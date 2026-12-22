# Xrayra Backend

FastAPI backend for the Xrayra radiology report generation prototype.

## Endpoints

```text
GET  /health
POST /analyze
```

`POST /analyze` accepts one chest X-ray image and returns the generated report, sentence-level findings, clinical highlights, a Grad-CAM heatmap encoded as base64 PNG, and the raw generated report.

## Prerequisite

Clone or download the original CvT2DistilGPT2 repository separately:

```bash
git clone https://github.com/aehrc/cvt2distilgpt2.git
```

Follow its instructions to obtain the required model and tokenizer files. The model implementation, dataset, and checkpoints are not duplicated in this repository.

## Setup

Use Python 3.10 for the upstream CvT implementation and its compatible PyTorch
runtime.

```bash
py -3.10 -m venv .venv
```

Windows PowerShell:

```bash
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

Linux/macOS:

```bash
python3.10 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Create the environment file:

```bash
Copy-Item .env.example .env
```

Set paths for your own environment:

```text
MODEL_SRC_DIR=/path/to/cvt2distilgpt2
DATASET_DIR=/path/to/cvt2distilgpt2/dataset
CKPT_ZOO_DIR=/path/to/cvt2distilgpt2/checkpoints
CHECKPOINT_PATH=/path/to/epoch=8-val_chen_cider=0.425092.ckpt
```

For single-image inference, the MIMIC-CXR images and annotation file are not
required. The trained checkpoint and local DistilGPT2 tokenizer/config files
under `CKPT_ZOO_DIR/distilgpt2` are required. The annotation file and dataset
images are needed only when running the model's training/evaluation setup.

## Run

```bash
python -m uvicorn app:app --host 127.0.0.1 --port 8000
```

## Test

```bash
python test_api.py path/to/chest_xray.jpg
```

## Important

Keep datasets, model checkpoints, `.env`, credentials, and machine-specific paths outside version control. Configure them locally through environment variables.
