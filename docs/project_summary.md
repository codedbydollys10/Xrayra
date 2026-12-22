# Project Summary

## Title

Explainable Automated Radiology Report Generation from Chest X-Ray Images Using a Hybrid CvT-21 and DistilGPT2 Framework

## Objective

To develop an AI-assisted system that generates radiology-style reports from chest X-ray images and provides explainable heatmap visualization.

## Final Approach

- Encoder: CvT-21
- Decoder: DistilGPT2
- Backend: FastAPI
- Frontend: Flutter
- Explainability: Grad-CAM heatmap
- Dataset workflow: MIMIC-CXR / MIMIC-CXR-JPG

## Main Contribution

The project adapts a research-based radiology report generation model into a complete application workflow:

```text
X-ray upload -> preprocessing -> model inference -> report generation -> Grad-CAM -> mobile display
```

## Final Evaluation Metrics Used

```text
BLEU-1: 0.47372
BLEU-2: 0.30414
BLEU-3: 0.22415
BLEU-4: 0.17514
CIDEr: 0.69515
METEOR: 0.20038
ROUGE: 0.37587
Clinical Example F1: 0.50797
Clinical Macro F1: 0.04828
Clinical Micro F1: 0.54397
Test Examples: 590
```

## Disclaimer

This is an academic prototype and must not be used as a replacement for a qualified radiologist.
