#!/usr/bin/env python3
"""Simulates the heating system with OMPython and prints two temperatures.

Usage: python3 /usr/share/clawbook-modelica/beispiele/heizung.py
"""

import tempfile
from pathlib import Path

from OMPython import ModelicaSystemOMC

MODEL_FILE = Path(__file__).with_name("Heizung.mo")


def main():
    with tempfile.TemporaryDirectory(prefix="heizung-") as work:
        system = ModelicaSystemOMC(work_directory=work)
        system.model(model_name="Heizung", model_file=MODEL_FILE)
        system.simulate()
        time, forward, back = system.getSolutions(
            ["time", "sensor_T_forward.T", "sensor_T_return.T"]
        )
        print("Zeit [s]  Vorlauf [degC]  Ruecklauf [degC]")
        step = max(1, len(time) // 12)
        # every step-th point and the last one, each once
        for i in sorted(set(range(0, len(time), step)) | {len(time) - 1}):
            print(f"{time[i]:8.0f}  {forward[i] - 273.15:14.2f}  {back[i] - 273.15:16.2f}")


if __name__ == "__main__":
    main()
