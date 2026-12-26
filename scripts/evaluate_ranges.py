from pathlib import Path
from reference import estimate_lag

directory = Path("recording_vectors")

for minimum, maximum in [(32, 40), (64, 80)]:

    manifest = []

    for path in sorted((directory / "frames").glob("*.hex")):

        samples = []

        for line in path.read_text().splitlines():

            value = int(line, 16)

            if value >= 32768:
                value -= 65536

            samples.append(value)

        lag, score = estimate_lag(samples, minimum, maximum)

        manifest.append(f"{path} {lag} {score}")

        print(minimum, maximum, path.name, lag)

    output = directory / f"manifest-{minimum}-{maximum}.txt"

    output.write_text("\n".join(manifest) + "\n")
