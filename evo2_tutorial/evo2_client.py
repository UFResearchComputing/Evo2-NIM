
import json
import urllib.request
import time
import os

BASE_URL = os.getenv(
    "EVO2_BASE_URL",
    "http://localhost:8000"
)


def generate(
    sequence,
    num_tokens=32,
    temperature=0.7,
    top_k=1,
    random_seed=42,
):
    payload = {
        "sequence": sequence,
        "num_tokens": num_tokens,
        "temperature": temperature,
        "top_k": top_k,
        "random_seed": random_seed,
        "enable_sampled_probs": True,
        "enable_elapsed_ms_per_token": True,
    }

    request = urllib.request.Request(
        f"{BASE_URL}/biology/arc/evo2/generate",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )

    start = time.perf_counter()

    with urllib.request.urlopen(request, timeout=300) as response:
        result = json.load(response)

    result["client_elapsed_seconds"] = (
        time.perf_counter() - start
    )

    return result


if __name__ == "__main__":

    sequence = "ACTGACTGACTGACTG"

    result = generate(sequence)

    print("Input sequence:")
    print(sequence)

    print("\nGenerated sequence:")
    print(result["sequence"])

    print("\nServer latency (ms):")
    print(result["elapsed_ms"])

    print("\nFull response:")
    print(json.dumps(result, indent=2))
