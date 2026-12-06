"""Cuts the subject in a box out of an image with ComfyUI's background removal (BiRefNet), for the icon's front layer.
usage: <comfyui-venv>/python3 cutout.py <image> <left> <top> <right> <bottom> <out.png>
Writes a full-size PNG that is transparent except for the subject."""
import io, json, sys, time, urllib.request
from PIL import Image
sys.path.insert(0, __import__("os").path.dirname(__file__))
from generate import upload, COMFY  # noqa: E402  (generate.py only runs its main code with arguments)

src, box, out = sys.argv[1], tuple(int(v) for v in sys.argv[2:6]), sys.argv[6]
scene = Image.open(src).convert("RGBA")
crop = scene.crop(box)
crop_path = out + ".crop.png"
crop.save(crop_path)
name = upload(crop_path)
flow = {
    "1": {"class_type": "LoadImage", "inputs": {"image": name}},
    "2": {"class_type": "LoadBackgroundRemovalModel", "inputs": {"bg_removal_name": "birefnet.safetensors"}},
    "3": {"class_type": "RemoveBackground", "inputs": {"bg_removal_model": ["2", 0], "image": ["1", 0]}},
    "4": {"class_type": "MaskToImage", "inputs": {"mask": ["3", 0]}},
    "5": {"class_type": "SaveImage", "inputs": {"images": ["4", 0], "filename_prefix": "omwtv_mask"}},
}
req = urllib.request.Request(COMFY + "/prompt", json.dumps({"prompt": flow}).encode(), {"Content-Type": "application/json"})
pid = json.load(urllib.request.urlopen(req))["prompt_id"]
while True:
    hist = json.load(urllib.request.urlopen(f"{COMFY}/history/{pid}"))
    if pid in hist and hist[pid].get("outputs"):
        img = hist[pid]["outputs"]["5"]["images"][0]
        break
    time.sleep(1)
q = f"filename={img['filename']}&subfolder={img['subfolder']}&type={img['type']}"
mask = Image.open(io.BytesIO(urllib.request.urlopen(f"{COMFY}/view?{q}").read())).convert("L").resize(crop.size)
layer = Image.new("RGBA", scene.size, (0, 0, 0, 0))
cut = crop.copy()
cut.putalpha(mask)
layer.paste(cut, box[:2])
layer.save(out)
print(out)
