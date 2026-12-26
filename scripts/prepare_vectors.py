from pathlib import Path
import random

from reference import estimate_lag

directory = Path("build/vectors")
directory.mkdir(parents=True, exist_ok=True)

manifest = []

for period in [40, 80, 128, 0]:

    if period == 0:
        samples = [0] * 1024

    else:
        rng = random.Random(period)

        pattern = [
            rng.randint(-16000, 16000)
            for i in range(period)
        ]

        samples = [
            pattern[i % period]
            for i in range(1024)
        ]

    lag, score = estimate_lag(samples, 32, 160)

    assert lag == period

    path = directory / f"period_{period}.hex"

    with open(path, "w") as file:
        for sample in samples:
            file.write(f"{sample & 0xFFFF:04x}\n")

    manifest.append(f"{path} {lag} {score}")

    print(f"PASS: period={period}, score={score}")

(directory / "manifest.txt").write_text(
    "\n".join(manifest) + "\n"
)
