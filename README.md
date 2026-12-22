# Xrayra: Explainable Chest X-Ray Report Generation

Xrayra is an academic, end-to-end AI-assisted radiology reporting prototype. It uses a CvT-21 visual encoder with a DistilGPT2 text decoder to generate radiology-style reports from chest X-ray images. The system also provides a Grad-CAM heatmap so users can inspect which image regions influenced the generated report.

> This is a clean public-repository package of a final-year project. The application integration is organized into `backend/` and `frontend/`. Large datasets, model checkpoints, generated build files, local paths, and temporary demo credentials are intentionally excluded.

## Features

- Upload a chest X-ray image through a Flutter mobile app.
- Send the image to a FastAPI backend for inference.
- Preprocess the image using RGB conversion, resizing, center cropping, tensor conversion, and ImageNet normalization.
- Generate a radiology-style report using CvT-21 + DistilGPT2.
- Extract sentence-level findings and clinical highlights.
- Generate a Grad-CAM heatmap for explainability.
- Display the generated report and heatmap in the Flutter app.
- Review patient details and export a clinical-style PDF report.

## Architecture

```text
Chest X-ray image
      |
      v
Flutter frontend
      |
      v
FastAPI backend
      |
      v
Image preprocessing
RGB -> Resize 448 -> CenterCrop 384 -> Tensor -> ImageNet normalization
      |
      v
CvT-21 visual encoder
      |
      v
DistilGPT2 decoder
      |
      v
Generated report + findings + highlights
      |
      v
Grad-CAM heatmap
      |
      v
JSON response -> Flutter UI
```

## Screenshots

These screenshots were captured from the previously working mobile build. Minor visual details may differ from the cleaned public source package.

<table>
  <tr>
    <td align="center"><img src="screenshots/login-page.jpg" width="220" alt="Xrayra login screen"><br><b>Login</b></td>
    <td align="center"><img src="screenshots/dashboard.jpg" width="220" alt="Xrayra dashboard"><br><b>Dashboard</b></td>
    <td align="center"><img src="screenshots/xray-analysis.jpg" width="220" alt="Chest X-ray upload and analysis"><br><b>X-ray Analysis</b></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/heatmap.jpg" width="220" alt="Grad-CAM heatmap"><br><b>Grad-CAM Heatmap</b></td>
    <td align="center"><img src="screenshots/generated-report.jpg" width="220" alt="Generated radiology report"><br><b>Generated Report</b></td>
    <td align="center"><img src="screenshots/patient-details.jpg" width="220" alt="Patient details form"><br><b>Patient Details</b></td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/pdf-report.jpg" width="220" alt="Exported clinical PDF report"><br><b>PDF Report</b></td>
  </tr>
</table>

## Repository Structure

```text
Xrayra/
├── backend/
│   ├── app.py
│   ├── requirements.txt
│   ├── .env.example
│   ├── test_api.py
│   └── README.md
├── frontend/
│   ├── lib/
│   ├── android/
│   ├── pubspec.yaml
│   └── README.md
├── notebooks/
│   └── README.md
├── docs/
│   ├── colab_backend_demo.md
│   ├── project_summary.md
│   └── public_release_checklist.md
├── screenshots/
│   ├── login-page.jpg
│   ├── dashboard.jpg
│   ├── xray-analysis.jpg
│   ├── heatmap.jpg
│   ├── generated-report.jpg
│   ├── patient-details.jpg
│   └── pdf-report.jpg
├── CITATION.bib
├── LICENSE
├── NOTICE.md
├── .gitignore
└── README.md
```

## Model Prerequisite

The public package does not duplicate the original CvT2DistilGPT2 model repository or its checkpoints. Clone or download the upstream implementation separately:

```bash
git clone https://github.com/aehrc/cvt2distilgpt2.git
```

Download the required model assets according to the upstream repository instructions, then configure their local paths through `backend/.env`.

## Backend Setup

```bash
cd backend
py -3.10 -m venv .venv
```

Windows:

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

Create the local environment file:

```bash
Copy-Item .env.example .env
```

Update `.env` with paths on your own system:

```text
MODEL_SRC_DIR=/path/to/cvt2distilgpt2
DATASET_DIR=/path/to/cvt2distilgpt2/dataset
CKPT_ZOO_DIR=/path/to/cvt2distilgpt2/checkpoints
CHECKPOINT_PATH=/path/to/epoch=8-val_chen_cider=0.425092.ckpt
```

For single-image inference, the full MIMIC-CXR dataset and annotation file are
not required. The trained MIMIC checkpoint and local DistilGPT2 config/tokenizer
files under `CKPT_ZOO_DIR/distilgpt2` are required. The dataset is needed only
for training or evaluation.

Run the backend:

```bash
python -m uvicorn app:app --host 127.0.0.1 --port 8000
```

Health endpoint:

```text
http://127.0.0.1:8000/health
```

Analyze an image after the server is ready:

```bash
python test_api.py path/to/chest_xray.jpg
```

## Frontend Setup

```bash
cd frontend
flutter pub get
flutter run
```

The default backend URL is:

```text
http://10.0.2.2:8000
```

This address is intended for an Android Emulator accessing a FastAPI server running on the host computer. Override it for a hosted backend or a physical phone:

```bash
flutter run --dart-define=API_BASE_URL=https://your-backend.example
```

```bash
flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LOCAL_IP:8000
```

If generated Android launcher files are missing in a fresh checkout, regenerate the Android platform scaffold before running the app:

```bash
flutter create . --platforms=android
```

## Preprocessing

```text
Image conversion: RGB
Resize: 448 x 448
Center crop: 384 x 384
Tensor scale: 0-255 to 0-1
Normalization mean: [0.485, 0.456, 0.406]
Normalization std: [0.229, 0.224, 0.225]
Final input shape: [1, 3, 384, 384]
```

## Model

- Visual encoder: CvT-21
- Text decoder: DistilGPT2
- Generation: beam search with 3 beams by default
- Explainability: Grad-CAM on the CvT visual encoder
- Backend framework: FastAPI
- Frontend framework: Flutter/Dart

## Project Contribution

The upstream research implementation primarily supports dataset-level training and evaluation. Xrayra adapts that work into an application workflow by adding:

- direct single-image inference,
- FastAPI endpoints,
- Flutter mobile integration,
- report post-processing,
- clinical-highlight extraction,
- Grad-CAM heatmap generation,
- base64 heatmap delivery to the mobile client,
- patient-detail entry and PDF report export,
- app-level testing and demonstration documentation.

## Credits and Citation

Xrayra uses the AEHRC CvT2DistilGPT2 implementation as the base model architecture:

- Upstream repository: https://github.com/aehrc/cvt2distilgpt2
- Paper: Nicolson, A., Dowling, J., & Koopman, B. (2023). *Improving chest X-ray report generation by leveraging warm starting*. Artificial Intelligence in Medicine, 144, 102633.
- DOI: https://doi.org/10.1016/j.artmed.2023.102633

A ready-to-use BibTeX entry is included in [`CITATION.bib`](CITATION.bib).

## Data and Model Files

Do not commit or redistribute the following through this repository:

- MIMIC-CXR or other restricted dataset files,
- trained `.ckpt`, `.pth`, `.pt`, `.bin`, or `.safetensors` files,
- local `.env` files,
- ngrok tokens, API keys, or other credentials,
- local Google Drive or workstation paths,
- Flutter and Gradle build output.

Follow the applicable dataset, checkpoint, and upstream-code license requirements when obtaining those resources.



## Disclaimer

Xrayra is an academic prototype. It is not a medical device and must not be used for clinical diagnosis, treatment decisions, or real-world medical decision-making without appropriate validation and review by qualified healthcare professionals.
