
from evo2_client import generate
import statistics
import csv

sequence = "ACGT" * 16
token_counts = [8, 16, 32, 64, 128]
repeats = 3

results = []

# Warmup request
generate(sequence, num_tokens=8)

for num_tokens in token_counts:

    latencies = []
    throughputs = []

    for trial in range(repeats):

        result = generate(
            sequence=sequence,
            num_tokens=num_tokens,
            top_k=1,
        )

        seconds = result["elapsed_ms"] / 1000
        generated = len(result["sequence"])

        if seconds > 0:
            latencies.append(seconds)
            throughputs.append(generated / seconds)

    if latencies:
        row = {
            "requested_tokens": num_tokens,
            "mean_latency_seconds": statistics.mean(
                latencies
            ),
            "mean_tokens_per_second": statistics.mean(
                throughputs
            ),
        }

        results.append(row)
        print(row)

if results:
    with open("benchmark_results.csv", "w", newline="") as f:

        writer = csv.DictWriter(
            f,
            fieldnames=results[0].keys()
        )

        writer.writeheader()
        writer.writerows(results)

    print("\nSaved benchmark_results.csv")
