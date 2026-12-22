<!-- ================= HEADER ================= -->

<div align="center">

# 🩻 XRAYRA

### Explainable AI-Powered Chest X-Ray Report Generation

**From Chest X-Ray Images to AI-Generated Radiology Reports**

An AI-assisted radiology reporting prototype combining computer vision,  
natural language generation, and visual explainability.

<br/>

![Python](https://img.shields.io/badge/Python-3.10-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-Backend-009688?style=for-the-badge&logo=fastapi&logoColor=white)
![PyTorch](https://img.shields.io/badge/PyTorch-Deep_Learning-EE4C2C?style=for-the-badge&logo=pytorch&logoColor=white)

<br/>

![AI](https://img.shields.io/badge/AI-Computer_Vision-8064A2?style=flat-square)
![NLP](https://img.shields.io/badge/NLP-Report_Generation-52796F?style=flat-square)
![Explainable AI](https://img.shields.io/badge/XAI-Grad--CAM-A66B79?style=flat-square)

</div>

---

## Overview

**Xrayra** is an academic AI-assisted radiology reporting application designed to generate radiology-style textual reports from chest X-ray images.

It combines a **CvT-21 visual encoder** with a **DistilGPT2 text decoder** to process medical images and generate corresponding textual findings.

Beyond report generation, Xrayra incorporates **Grad-CAM-based visual explainability**, allowing users to inspect image regions associated with the model's visual activations.

The application connects a Flutter mobile interface with a FastAPI inference backend, providing an integrated workflow for image submission, AI-assisted report generation, result visualization, patient information entry, and PDF report export.

---

## Core Capabilities

<table>
<tr>
<td width="50%" valign="top">

### 01 / Intelligent Image Analysis

- Chest X-ray image upload
- RGB image conversion
- Automated image preprocessing
- CvT-21 visual feature extraction

</td>
<td width="50%" valign="top">

### 02 / AI Report Generation

- DistilGPT2-based text generation
- Radiology-style report generation
- Beam search decoding
- Sentence-level finding extraction

</td>
</tr>
<tr>
<td width="50%" valign="top">

### 03 / Visual Explainability

- Grad-CAM heatmap generation
- Visual activation inspection
- Base64 heatmap transmission
- Frontend heatmap visualization

</td>
<td width="50%" valign="top">

### 04 / Clinical Report Workflow

- Patient information entry
- Clinical highlight extraction
- Generated report visualization
- PDF report export

</td>
</tr>
</table>

---

## System Architecture

Xrayra follows a client-server architecture that separates mobile application functionality from AI inference and image processing.

<div align="center">

### Application Workflow

</div>

```mermaid
flowchart TB
    A(["Chest X-Ray Image"]) --> B["Flutter Mobile Application"]
    B --> C["FastAPI Backend"]
    C --> D["Image Validation & Preprocessing"]

    D --> E["CvT-21 Visual Encoder"]

    E --> F["Visual Feature Extraction"]
    F --> G["DistilGPT2 Text Decoder"]

    G --> H["Radiology Report Generation"]

    E --> I["Grad-CAM Explainability"]

    H --> J["Findings & Clinical Highlights"]
    I --> K["Heatmap Generation"]

    J --> L["Structured JSON Response"]
    K --> L

    L --> M["Flutter Results Interface"]

    M --> N["Generated Report"]
    M --> O["Grad-CAM Heatmap"]
    M --> P["Patient Details & PDF Export"]

    style A fill:#263d38,color:#ffffff,stroke:#52796f
    style E fill:#40334c,color:#ffffff,stroke:#80649b
    style G fill:#40334c,color:#ffffff,stroke:#80649b
    style I fill:#50343d,color:#ffffff,stroke:#a66b79
    style M fill:#263d38,color:#ffffff,stroke:#52796f
```

### AI Inference Pipeline

The image processing and report generation pipeline consists of the following stages:

```mermaid
flowchart TD
    A["Input Chest X-Ray"] --> B["RGB Conversion"]
    B --> C["Resize: 448 × 448"]
    C --> D["Center Crop: 384 × 384"]
    D --> E["Tensor Conversion"]
    E --> F["ImageNet Normalization"]

    F --> G["CvT-21 Encoder"]
    G --> H["Visual Feature Representations"]

    H --> I["DistilGPT2 Decoder"]
    I --> J["Beam Search: 3 Beams"]
    J --> K["Generated Radiology Report"]

    H --> L["Grad-CAM"]
    L --> M["Explainability Heatmap"]

    K --> N["Finding Extraction"]
    M --> O["Visual Explanation"]
    N --> P["Inference Results"]
    O --> P

    P --> Q["Structured API Response"]
```

---

## AI Model Architecture

Xrayra uses a vision-language architecture consisting of two primary components.

| Component | Model | Responsibility |
|:---|:---|:---|
| Visual Encoder | CvT-21 | Extracts visual features from chest X-ray images. |
| Text Decoder | DistilGPT2 | Generates radiology-style textual reports. |
| Explainability | Grad-CAM | Visualizes image activation regions. |
| Decoding Strategy | Beam Search | Generates reports using a default beam width of 3. |

### Image Preprocessing

Each image is transformed into a standardized tensor before being passed to the visual encoder.

| Parameter | Configuration |
|:---|:---|
| Color Space | RGB |
| Initial Resize | 448 × 448 |
| Center Crop | 384 × 384 |
| Tensor Scaling | 0–255 to 0–1 |
| Normalization Mean | `[0.485, 0.456, 0.406]` |
| Normalization Std | `[0.229, 0.224, 0.225] |
| Final Tensor Shape | `[1, 3, 384, 384]` |

---

## Technology Stack

<div align="center">

| Layer | Technologies |
|:---|:---|
| Mobile Application | Flutter, Dart |
| Backend & API | Python, FastAPI, Uvicorn |
| Deep Learning | PyTorch |
| Visual Understanding | CvT-21 |
| Natural Language Generation | DistilGPT2 |
| Explainable AI | Grad-CAM |
| Image Processing | PIL, PyTorch |
| Development | Git, GitHub, VS Code, Android Studio |

</div>

---

## Repository Structure

```text
Xrayra/
│
├── backend/
│   ├── app.py
│   ├── requirements.txt
│   ├── .env.example
│   ├── test_api.py
│   └── README.md
│
├── frontend/
│   ├── lib/
│   ├── android/
│   ├── pubspec.yaml
│   └── README.md
│
├── notebooks/
│   └── README.md
│
├── docs/
│   ├── colab_backend_demo.md
│   ├── project_summary.md
│   └── public_release_checklist.md
│
├── CITATION.bib
├── LICENSE
├── NOTICE.md
├── .gitignore
└── README.md
```

---

## Getting Started

### Prerequisites

Ensure the following tools are installed:

- Python 3.10
- Flutter SDK
- Dart SDK
- Git
- Android Studio or an Android emulator

### 1. Clone the Repository

```bash
git clone <YOUR_XRAYRA_REPOSITORY_URL>
cd Xrayra
```

### 2. Obtain the Model Assets

Xrayra builds upon the AEHRC CvT2DistilGPT2 research implementation.

Clone the upstream repository separately:

```bash
git clone https://github.com/aehrc/cvt2distilgpt2.git
```

Download the required trained checkpoint and DistilGPT2 configuration/tokenizer files by following the upstream repository instructions.

**Note:** Model checkpoints and restricted datasets are intentionally excluded from Xrayra.

### 3. Configure the Backend

```powershell
cd backend

py -3.10 -m venv .venv

.\.venv\Scripts\Activate.ps1

python -m pip install --upgrade pip

pip install -r requirements.txt
```

### 4. Configure Environment Variables

Create your environment file:

```powershell
Copy-Item .env.example .env
```

Configure the local model paths inside `backend/.env`:

```env
MODEL_SRC_DIR=/path/to/cvt2distilgpt2
DATASET_DIR=/path/to/cvt2distilgpt2/dataset
CKPT_ZOO_DIR=/path/to/cvt2distilgpt2/checkpoints
CHECKPOINT_PATH=/path/to/epoch=8-val_chen_cider=0.425092.ckpt
```

Replace the example paths with the actual locations of your model assets.

> The full MIMIC-CXR dataset is not required for single-image inference. The trained checkpoint and local DistilGPT2 configuration/tokenizer files are required.

### 5. Start the Backend

```powershell
python -m uvicorn app:app --host 127.0.0.1 --port 8000
```

Check backend availability:

```text
http://127.0.0.1:8000/health
```

### 6. Test Image Inference

```powershell
python test_api.py path/to/chest_xray.jpg
```

### 7. Run the Flutter Application

Open another terminal:

```powershell
cd frontend

flutter pub get

flutter run
```

The default backend URL is configured for an Android emulator:

```text
http://10.0.2.2:8000
```

For a physical Android device:

```powershell
flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LOCAL_IP:8000
```

For a hosted backend:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-backend.example
```

If the Android platform scaffold is missing:

```powershell
flutter create . --platforms=android
```

---

## Project Contributions

Xrayra transforms an existing research-oriented model implementation into an application-level workflow.

The application integration introduces:

- Single-image inference through a dedicated backend workflow.
- FastAPI REST API integration.
- Flutter mobile application integration.
- Image preprocessing and inference orchestration.
- Report post-processing and sentence-level finding extraction.
- Clinical highlight extraction.
- Grad-CAM heatmap generation.
- Base64 heatmap delivery to the mobile frontend.
- Patient information entry and report review.
- Clinical-style PDF report export.
- API testing and demonstration documentation.

---

## Research & Acknowledgements

Xrayra is built upon the research work and implementation provided by the **Australian e-Health Research Centre (AEHRC)**.

**Original Implementation**

[AEHRC – CvT2DistilGPT2](https://github.com/aehrc/cvt2distilgpt2)

**Research Publication**

Nicolson, A., Dowling, J., & Koopman, B. (2023).

*Improving chest X-ray report generation by leveraging warm starting.*

Artificial Intelligence in Medicine, 144, 102633.

**DOI:** [10.1016/j.artmed.2023.102633](https://doi.org/10.1016/j.artmed.2023.102633)

See [`CITATION.bib`](CITATION.bib) for the BibTeX reference.

---

## Data & Model Asset Policy

The following files are intentionally excluded from the public repository:

- MIMIC-CXR and other restricted medical datasets.
- Model checkpoints (`.ckpt`, `.pth`, `.pt`, `.bin`, `.safetensors`).
- Local `.env` files.
- API keys and credentials.
- Local machine and Google Drive paths.
- Flutter and Gradle build artifacts.

Users must obtain model assets independently and comply with applicable dataset access, licensing, and redistribution requirements.

---

## Disclaimer

Xrayra is an academic research and software development prototype. It is not a certified medical device and must not be considered a replacement for professional radiological assessment.

Generated reports and visual heatmaps may contain errors and require validation by qualified healthcare professionals. The application must not be used independently for clinical diagnosis, treatment decisions, or real-world medical decision-making.

---

<div align="center">

### XRAYRA

**Making Medical Imaging More Explainable Through AI.**

Built with Python · Flutter · PyTorch

<br/>

*An academic exploration of computer vision, natural language generation, and explainable AI.*

</div>
