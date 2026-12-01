from evo2_client import generate

sequences = {
    "AT-rich": "ATATATATATATATAT",
    "GC-rich": "GCGCGCGCGCGCGCGC",
    "Mixed": "ACGTACGTACGTACGT",
    "Homopolymer": "AAAAAAAAAAAAAAAA",
}

for name, sequence in sequences.items():

    result = generate(
        sequence=sequence,
        num_tokens=16,
        temperature=0.7,
        top_k=1,
    )

    generated = result["sequence"]

    gc_content = (
        (generated.count("G") + generated.count("C"))
        / len(generated) * 100
    ) if generated else 0

    print(f"\nSequence type: {name}")
    print(f"Input:         {sequence}")
    print(f"Generated:     {generated}")
    print(f"GC content:    {gc_content:.2f}%")
    print(f"Latency:       {result['elapsed_ms']} ms")
