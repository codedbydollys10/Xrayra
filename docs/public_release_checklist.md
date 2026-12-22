# Public Release Checklist

Before publishing or updating the repository:

- Confirm no `.env`, access token, API key, ngrok token, or live temporary URL is present.
- Confirm no dataset image, checkpoint, model weight, training output, or generated build folder is tracked.
- Confirm screenshots contain only data that is approved for public distribution.
- Confirm any chest X-ray visible in screenshots can legally be redistributed and contains no patient-identifying information.
- Run `python -m py_compile backend/app.py backend/test_api.py`.
- Run `flutter analyze` and a test build in an environment with Flutter installed.
- Review `LICENSE`, `NOTICE.md`, and `CITATION.bib` before release.
