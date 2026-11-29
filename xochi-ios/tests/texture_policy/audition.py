"""Try two native Godot ASTC encodings against painted sources at player-view scales.

Run with Python, Pillow, NumPy, CPU PyTorch and the Godot editor on PATH:
    python3 tests/texture_policy/audition.py
The model is used only inside this experiment. JSON is written to stdout.
"""

import json
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import torch
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SCALES = (0.125, 0.25, 0.5, 0.833, 1.0)
# Price per GPU byte/texel in units of mean absolute 8-bit RGB error.
PRICES = (0.25, 0.75, 1.5, 3.0, 6.0)
HOLDOUT = {"trenza-pov", "mercado-pov", "canal-cedar"}


def rgb(image, size):
    return np.asarray(image.resize(size, Image.Resampling.LANCZOS), dtype=np.float32)


def collect(directory):
    features, costs, names = [], [], []
    files = sorted(directory.glob("*-4.png"))
    if len(files) != 9:
        raise RuntimeError(f"Expected nine decoded artworks, found {len(files)}")
    for path in files:
        name = path.stem.removesuffix("-4")
        original = Image.open(ROOT / "assets" / (name + ".webp")).convert("RGB")
        fine = Image.open(path).convert("RGB")
        coarse = Image.open(directory / (name + "-8.png")).convert("RGB")
        for scale in SCALES:
            size = tuple(max(1, round(x * scale)) for x in original.size)
            source = rgb(original, size)
            gradient = sum(np.abs(np.diff(source, axis=i)).mean() for i in (0, 1))
            fine_error = np.abs(rgb(fine, size) - source).mean().item()
            coarse_error = np.abs(rgb(coarse, size) - source).mean().item()
            for price in PRICES:
                # ASTC 4x4 is 1 byte/texel and ASTC 8x8 is 0.25, before mip padding.
                costs.append([fine_error + price, coarse_error + 0.25 * price])
                features.append([np.log2(scale), np.log2(price), np.log2(1 + gradient)])
                names.append(name)
    return np.array(features), np.array(costs), np.array(names)


def predict(features, costs, held):
    torch.set_num_threads(1)
    torch.manual_seed(27)
    training = features[~held]
    normalized = (features - training.mean(axis=0)) / training.std(axis=0)
    train = torch.tensor(normalized[~held], dtype=torch.float32)
    loss_table = torch.tensor(costs[~held], dtype=torch.float32)
    policy = torch.nn.Sequential(torch.nn.Linear(3, 8), torch.nn.Tanh(), torch.nn.Linear(8, 2))
    optimizer = torch.optim.Adam(policy.parameters(), lr=0.012)
    for _ in range(1400):
        actions = torch.distributions.Categorical(logits=policy(train))
        choice = actions.sample()
        # The measured mean of both actions is an action-independent baseline.
        advantage = loss_table.mean(dim=1) - loss_table.gather(1, choice[:, None]).squeeze(1)
        loss = -(actions.log_prob(choice) * advantage).mean() - 0.012 * actions.entropy().mean()
        optimizer.zero_grad()
        loss.backward()
        optimizer.step()
    with torch.no_grad():
        return policy(torch.tensor(normalized[held], dtype=torch.float32)).argmax(dim=1).numpy()


def audition(directory):
    features, costs, names = collect(directory)
    held = np.isin(names, sorted(HOLDOUT))
    measured = costs[held]
    best = measured.argmin(axis=1)
    # Simple calibration table: mean training cost for each scale and price.
    scales_prices = features[:, :2]
    table = {tuple(key): costs[~held & np.all(scales_prices == key, axis=1)].mean(axis=0).argmin()
             for key in np.unique(scales_prices, axis=0)}
    choices = {
        "fixed_astc8": np.ones(len(best), dtype=int),
        "calibration_table": np.array([table[tuple(k)] for k in scales_prices[held]]),
        "neural_bandit": predict(features, costs, held),
        "measured_search": best,
    }
    result = {"train_assets": sorted(set(names[~held])), "held_assets": sorted(HOLDOUT),
              "scales": SCALES, "prices": PRICES}
    for label, actions in choices.items():
        taken = measured[np.arange(len(best)), actions]
        result[label] = {"mean_cost": round(float(taken.mean()), 5),
                         "gap_to_exact_search": round(float((taken - measured.min(axis=1)).mean()), 5),
                         "matching_exact": int((actions == best).sum()), "scenarios": len(best),
                         "fine_astc4": int((actions == 0).sum())}
    return result


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="xochi-texture-policy-") as work:
        subprocess.run(["godot", "--headless", "--path", str(ROOT), "--script",
                        str(Path(__file__).with_name("decode.gd")), "--", work],
                       check=True, stdout=subprocess.DEVNULL)
        print(json.dumps(audition(Path(work)), indent=2))
