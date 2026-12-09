extends RefCounted
# XML is object metadata; the engine constructs the actual procedural geometry.
static func build_from_xml(path: String) -> Node3D:
    var parser:=XMLParser.new()
    if parser.open(path)!=OK:
        push_error("Cannot open XML object: "+path)
        return Node3D.new()
    var root:=Node3D.new()
    var mesh_instance: MeshInstance3D
    while parser.read()==OK:
        if parser.get_node_type()!=XMLParser.NODE_ELEMENT: continue
        match parser.get_node_name():
            "object": root.name=parser.get_named_attribute_value("id")
            "box":
                var box:=BoxMesh.new()
                box.size=Vector3(float(parser.get_named_attribute_value("x")),float(parser.get_named_attribute_value("y")),float(parser.get_named_attribute_value("z")))
                mesh_instance=MeshInstance3D.new()
                mesh_instance.mesh=box
                root.add_child(mesh_instance)
            "color":
                if mesh_instance:
                    var mat:=StandardMaterial3D.new()
                    mat.albedo_color=Color(float(parser.get_named_attribute_value("r")),float(parser.get_named_attribute_value("g")),float(parser.get_named_attribute_value("b")))
                    mesh_instance.material_override=mat
            "position":
                root.position=Vector3(float(parser.get_named_attribute_value("x")),float(parser.get_named_attribute_value("y")),float(parser.get_named_attribute_value("z")))
    return root
