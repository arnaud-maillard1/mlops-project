"""Send the documents selected for the dataset to the model, as a user of Open WebUI would.

    python -m eval.dataset.send_requests path/to/documents --request "Summarize this document."

Every .txt file of the folder is sent with the same request, using the `generation` settings
of params.yaml (system prompt, user template, temperature...). The requests are not tagged
`eval`: their traces appear in Langfuse like user traffic, ready to be annotated.
"""

import argparse
from pathlib import Path

from eval.pipeline.generate import prepare_messages
from eval.pipeline.llm import chat
from eval.pipeline.params import load_params


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", type=Path, help="folder of the documents, one .txt file per document")
    parser.add_argument("--request", required=True, help="request sent with every document")
    args = parser.parse_args()

    generation = load_params()["generation"]
    files = sorted(args.folder.glob("*.txt"))
    for i, file in enumerate(files, 1):
        chat(
            prepare_messages(args.request, file.read_text(encoding="utf-8"), generation),
            generation["temperature"],
            generation["max_tokens"],
            generation["reasoning"],
            eval_traffic=False,  # simulates a user: the trace must be annotable
        )
        print(f"{i}/{len(files)} {file.name}")


if __name__ == "__main__":
    main()
