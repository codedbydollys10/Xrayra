# Colab Backend Demo Guide

Xrayra can be demonstrated with its FastAPI backend running in Google Colab and exposed through ngrok. Keep all credentials and machine-specific paths out of committed notebooks and source files.

## 1. Mount Drive if your private assets are stored there

```python
from google.colab import drive
drive.mount('/content/drive')
```

## 2. Enter private runtime paths interactively

```python
import os

PROJECT_DIR = input('Xrayra repository directory: ').strip()
MODEL_SRC_DIR = input('Original cvt2distilgpt2 directory: ').strip()
DATASET_DIR = input('Processed dataset directory: ').strip()
CKPT_ZOO_DIR = input('Checkpoint zoo directory: ').strip()
CHECKPOINT_PATH = input('Selected model checkpoint path: ').strip()

os.environ['MODEL_SRC_DIR'] = MODEL_SRC_DIR
os.environ['DATASET_DIR'] = DATASET_DIR
os.environ['CKPT_ZOO_DIR'] = CKPT_ZOO_DIR
os.environ['CHECKPOINT_PATH'] = CHECKPOINT_PATH
os.chdir(os.path.join(PROJECT_DIR, 'backend'))
```

## 3. Install dependencies

```python
!pip install -q -r requirements.txt
!pip install -q pyngrok nest_asyncio
```

## 4. Configure ngrok without exposing the token

```python
from getpass import getpass
from pyngrok import ngrok

ngrok_token = getpass('Paste ngrok auth token: ')
ngrok.set_auth_token(ngrok_token)
ngrok.kill()

public_url = ngrok.connect(8000)
base_url = public_url.public_url
print('Base URL:', base_url)
```

## 5. Start the cleaned FastAPI application

```python
import nest_asyncio
import threading
import time
import uvicorn

nest_asyncio.apply()

from app import app

def run_server():
    uvicorn.run(app, host='0.0.0.0', port=8000)

server_thread = threading.Thread(target=run_server, daemon=True)
server_thread.start()
time.sleep(8)

print(base_url.rstrip('/') + '/health')
```

## 6. Point the Flutter app to the temporary URL

```bash
flutter run --dart-define=API_BASE_URL=https://your-temporary-ngrok-url.example
```

ngrok addresses are temporary. Do not commit a live URL or auth token to the repository.
