"""Generates candidate art for the app icon with ComfyUI (Flux Schnell) at 127.0.0.1:8188.
usage: python3 generate.py "<prompt>" <count> <width> <height> <out-prefix> [<start-image> <denoise>]
With a start image it repaints that image (image-to-image) instead of starting from noise."""
import json, sys, time, urllib.request, random

COMFY = "http://127.0.0.1:8188"

def post(path, data):
    req = urllib.request.Request(COMFY + path, json.dumps(data).encode(), {"Content-Type": "application/json"})
    return json.load(urllib.request.urlopen(req))

def upload(path):
    import uuid
    boundary = uuid.uuid4().hex
    name = path.split("/")[-1]
    body = (f"--{boundary}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{name}\"\r\n"
            f"Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + f"\r\n--{boundary}--\r\n".encode()
    req = urllib.request.Request(COMFY + "/upload/image", body, {"Content-Type": f"multipart/form-data; boundary={boundary}"})
    return json.load(urllib.request.urlopen(req))["name"]

def workflow(prompt, width, height, seed, start=None, denoise=1.0):
    flow = {
        "1": {"class_type": "CheckpointLoaderSimple", "inputs": {"ckpt_name": "flux1-schnell-fp8.safetensors"}},
        "2": {"class_type": "CLIPTextEncode", "inputs": {"text": prompt, "clip": ["1", 1]}},
        "3": {"class_type": "CLIPTextEncode", "inputs": {"text": "", "clip": ["1", 1]}},
        "4": {"class_type": "EmptyLatentImage", "inputs": {"width": width, "height": height, "batch_size": 1}},
        "5": {"class_type": "KSampler", "inputs": {"model": ["1", 0], "positive": ["2", 0], "negative": ["3", 0],
              "latent_image": ["4", 0], "seed": seed, "steps": 4, "cfg": 1.0, "sampler_name": "euler",
              "scheduler": "simple", "denoise": 1.0}},
        "6": {"class_type": "VAEDecode", "inputs": {"samples": ["5", 0], "vae": ["1", 2]}},
        "7": {"class_type": "SaveImage", "inputs": {"images": ["6", 0], "filename_prefix": "omwtv_icon"}},
    }
    if start:
        flow["8"] = {"class_type": "LoadImage", "inputs": {"image": start}}
        flow["4"] = {"class_type": "VAEEncode", "inputs": {"pixels": ["8", 0], "vae": ["1", 2]}}
        flow["5"]["inputs"]["denoise"] = denoise
    return flow

if __name__ == "__main__":
    prompt, count, width, height, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
    start = upload(sys.argv[6]) if len(sys.argv) > 6 else None
    denoise = float(sys.argv[7]) if len(sys.argv) > 7 else 1.0
    for i in range(count):
        seed = random.randrange(2**32)
        pid = post("/prompt", {"prompt": workflow(prompt, width, height, seed, start, denoise)})["prompt_id"]
        while True:
            hist = json.load(urllib.request.urlopen(f"{COMFY}/history/{pid}"))
            if pid in hist and hist[pid].get("outputs"):
                img = hist[pid]["outputs"]["7"]["images"][0]
                break
            time.sleep(1)
        q = f"filename={img['filename']}&subfolder={img['subfolder']}&type={img['type']}"
        data = urllib.request.urlopen(f"{COMFY}/view?{q}").read()
        path = f"{out}-{i + 1}-seed{seed}.png"
        open(path, "wb").write(data)
        print(path)
