#!/usr/bin/env python3
"""Writes a small IFC4 example building: one storey, three rooms, a radiator
in each room.

Usage: python3 beispielhaus-erzeugen.py [OUTPUT.ifc]   (default beispielhaus.ifc)

beispielhaus.ifc next to this script was written with it. The file is meant
for trying out ifcopenshell, not as a model of a real building.
"""

import sys

import ifcopenshell
import ifcopenshell.api.aggregate
import ifcopenshell.api.context
import ifcopenshell.api.geometry
import ifcopenshell.api.project
import ifcopenshell.api.pset
import ifcopenshell.api.root
import ifcopenshell.api.spatial
import ifcopenshell.api.unit
import numpy
from ifcopenshell.util.shape_builder import ShapeBuilder, V

ROOM_HEIGHT = 2.5  # m

# name, long name, origin x/y, width (x), depth (y), design temperature degC,
# output of the radiator W
ROOMS = [
    ("R01", "Wohnen", 0.0, 0.0, 5.0, 4.0, 20.0, 1500.0),
    ("R02", "Schlafen", 5.0, 0.0, 3.5, 4.0, 18.0, 800.0),
    ("R03", "Bad", 5.0, 4.0, 3.5, 2.5, 24.0, 600.0),
]


def placement(x, y, z):
    matrix = numpy.eye(4)
    matrix[:3, 3] = (x, y, z)
    return matrix


def box(model, body, product, width, depth, height):
    """Gives PRODUCT a box as body, standing on its placement."""
    builder = ShapeBuilder(model)
    profile = builder.rectangle(size=V(width, depth))
    solid = builder.extrude(profile, magnitude=height)
    representation = builder.get_representation(context=body, items=[solid])
    ifcopenshell.api.geometry.assign_representation(model, product=product, representation=representation)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "beispielhaus.ifc"
    model = ifcopenshell.api.project.create_file(version="IFC4")
    create = lambda cls, **kw: ifcopenshell.api.root.create_entity(model, ifc_class=cls, **kw)

    project = create("IfcProject", name="Beispielhaus")
    ifcopenshell.api.unit.assign_unit(model)  # SI: metre, square metre, cubic metre
    context = ifcopenshell.api.context.add_context(model, context_type="Model")
    body = ifcopenshell.api.context.add_context(
        model, context_type="Model", context_identifier="Body", target_view="MODEL_VIEW", parent=context
    )

    site = create("IfcSite", name="Grundstück")
    building = create("IfcBuilding", name="Beispielhaus")
    storey = create("IfcBuildingStorey", name="EG")
    ifcopenshell.api.aggregate.assign_object(model, relating_object=project, products=[site])
    ifcopenshell.api.aggregate.assign_object(model, relating_object=site, products=[building])
    ifcopenshell.api.aggregate.assign_object(model, relating_object=building, products=[storey])
    for element in (site, building, storey):
        ifcopenshell.api.geometry.edit_object_placement(model, product=element, matrix=placement(0, 0, 0))

    for name, long_name, x, y, width, depth, temperature, output in ROOMS:
        space = create("IfcSpace", name=name, predefined_type="INTERNAL")
        space.LongName = long_name
        ifcopenshell.api.aggregate.assign_object(model, relating_object=storey, products=[space])
        ifcopenshell.api.geometry.edit_object_placement(model, product=space, matrix=placement(x, y, 0))
        box(model, body, space, width, depth, ROOM_HEIGHT)
        qto = ifcopenshell.api.pset.add_qto(model, product=space, name="Qto_SpaceBaseQuantities")
        ifcopenshell.api.pset.edit_qto(
            model,
            qto=qto,
            properties={
                "NetFloorArea": width * depth,
                "NetVolume": width * depth * ROOM_HEIGHT,
                "Height": ROOM_HEIGHT,
            },
        )
        pset = ifcopenshell.api.pset.add_pset(model, product=space, name="Pset_SpaceThermalRequirements")
        ifcopenshell.api.pset.edit_pset(model, pset=pset, properties={"SpaceTemperature": temperature})

        heater = create("IfcSpaceHeater", name=f"HK-{name}", predefined_type="RADIATOR")
        ifcopenshell.api.spatial.assign_container(model, relating_structure=space, products=[heater])
        # Under the middle of the outer wall at y = origin of the room.
        ifcopenshell.api.geometry.edit_object_placement(
            model, product=heater, matrix=placement(x + width / 2 - 0.5, y + 0.05, 0.15)
        )
        box(model, body, heater, 1.0, 0.1, 0.6)
        pset = ifcopenshell.api.pset.add_pset(model, product=heater, name="Pset_SpaceHeaterTypeCommon")
        ifcopenshell.api.pset.edit_pset(
            model,
            pset=pset,
            properties={"OutputCapacity": output, "PlacementType": "WALL", "HeatTransferDimension": "PLATE"},
        )

    model.write(out)
    print(f"{out}: {len(model.by_type('IfcSpace'))} IfcSpace, {len(model.by_type('IfcSpaceHeater'))} IfcSpaceHeater")


if __name__ == "__main__":
    main()
