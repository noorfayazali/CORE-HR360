import os

base_dir = r"C:\Users\My\.gemini\antigravity\brain\cb74ed68-b611-49cf-a277-78ef08079d6b"

files = [
    "abstract_and_lists.md",
    "chapter1_introduction.md",
    "chapter2_literature_review.md",
    "chapter3_srs.md",
    "chapter4_system_design.md",
    "chapter5_sample_code.md",
    "chapter6_implementation.md",
    "chapter7_testing.md",
    "chapter8_9_10.md"
]

output_file = os.path.join(base_dir, "HR360_Project_Report.md")

with open(output_file, "w", encoding="utf-8") as outfile:
    for fname in files:
        fpath = os.path.join(base_dir, fname)
        if os.path.exists(fpath):
            with open(fpath, "r", encoding="utf-8") as infile:
                outfile.write(infile.read())
                outfile.write("\n\n---\n\n")

print("Successfully compiled final report into " + output_file)
