"""Run the converter's own parser with the image conversion step replaced."""

import runpy
import sys

sys.argv = sys.argv[1:]
main = runpy.run_path(sys.argv[0])["main"]


def report_options(input_path, **options):
    print(f"input={input_path}")
    for name in sorted(options):
        print(f"{name}={options[name]}")
    return 0


main.__globals__["convert"] = report_options
main()
