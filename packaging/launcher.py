"""Entry script for the frozen KeepFrame.exe (PyInstaller needs a top-level script)."""

import multiprocessing

from keepframe.__main__ import main

if __name__ == "__main__":
    multiprocessing.freeze_support()
    raise SystemExit(main())
