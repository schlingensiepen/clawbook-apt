#!/usr/bin/env python3
"""Lists the rooms (IfcSpace) and radiators (IfcSpaceHeater) of an IFC file.

Usage: python3 raeume-und-heizkoerper.py [FILE.ifc]
Without FILE it reads beispielhaus.ifc next to this script.
"""

import sys
from pathlib import Path

import ifcopenshell
import ifcopenshell.util.element


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else Path(__file__).with_name("beispielhaus.ifc")
    model = ifcopenshell.open(path)
    print(f"{path} ({model.schema})")

    spaces = model.by_type("IfcSpace")
    print(f"\nRäume (IfcSpace): {len(spaces)}")
    for space in spaces:
        psets = ifcopenshell.util.element.get_psets(space)
        area = psets.get("Qto_SpaceBaseQuantities", {}).get("NetFloorArea")
        temperature = psets.get("Pset_SpaceThermalRequirements", {}).get("SpaceTemperature")
        details = []
        if area is not None:
            details.append(f"{area:.1f} m²")
        if temperature is not None:
            details.append(f"{temperature:.0f} °C")
        print(f"  {space.Name or '-':6} {space.LongName or '-':12} {', '.join(details)}")

    heaters = model.by_type("IfcSpaceHeater")
    print(f"\nHeizkörper (IfcSpaceHeater): {len(heaters)}")
    for heater in heaters:
        container = ifcopenshell.util.element.get_container(heater)
        room = container.Name if container is not None else "-"
        output = ifcopenshell.util.element.get_psets(heater).get("Pset_SpaceHeaterTypeCommon", {}).get("OutputCapacity")
        power = f"{output:.0f} W" if output is not None else "-"
        print(f"  {heater.Name or '-':8} in {room:6} {power}")


if __name__ == "__main__":
    main()
