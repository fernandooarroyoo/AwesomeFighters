extends MeshInstance3D


@export var textura_cubo: Texture2D

func calcNormales( verts : PackedVector3Array, 
				   tris  : PackedInt32Array ) -> PackedVector3Array :

	## Paso 1: comprobar precondiciones
	assert( verts.size() >= 3 , "CalcNormales: la malla debe tener al menos 3 vértices" )
	assert( tris.size() % 3 == 0 , "CalcNormales: el número de enteros en 'tris' debe ser múltiplo de 3")
	
	var nv : int = verts.size()  ## número de vértices
	var nt : int = tris.size()/3 ## número de triángulos
	
	# Paso 2: inicializa normales a cero
	var normales := PackedVector3Array([]) 
	for i in nv:
		normales.append( Vector3.ZERO )
	
	# Paso 3: sumar en cada vértice las normales de sus tris. adyacentes
	for it in nt :
		var t := Vector3i( tris[3*it+0], tris[3*it+1], tris[3*it+2] )
		var a := verts[t[0]] ; 
		var b := verts[t[1]] ; 
		var c := verts[t[2]] ; 
		var normal_tri := (c-a).cross(b-a).normalized()
		for ivt in 3 :
			normales[t[ivt]] += normal_tri
	
	# Paso 4: normalizar normales
	for iv in nv:
		normales[iv] = normales[iv].normalized()
	
	# Hecho
	return normales


func _ready() -> void:
	var V := PackedVector3Array([
			# 0, 1, 2, 3
			Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0),
			# 4, 5, 6, 7
			Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1),
			
			
			# 8, 9, 10, 11
			Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0),
			# 12, 13, 14, 15
			Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1),
			
			
			
			# 16, 17, 18, 19
			Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0),
			# 20, 21, 22, 23
			Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(0, 1, 1),
		])
		
	var T := PackedInt32Array([
		 0,  1,  2,    0,  2,  3, # Z- 
		 4,  7,  6,    4,  6,  5, # Z+ 
		 8, 11, 15,    8, 15, 12, # X- 
		13, 14, 10,   13, 10,  9, # X+ 
		23, 19, 18,   23, 18, 22, # Y+ 
		16, 20, 21,   16, 21, 17, # Y- 
	])
	
	var N := calcNormales(V,T)
	var UVs := PackedVector2Array()
	UVs.resize(24)
	
	
	UVs[4] = Vector2(0, 1) 
	UVs[5] = Vector2(0.5,1) 
	UVs[6] = Vector2(0.5,0)
	UVs[7] = Vector2(0,0) 
	
	#la distinta
	UVs[23] = Vector2(0.5, 1) 
	UVs[19] = Vector2(0.5,0) 
	UVs[18] = Vector2(1,0)
	UVs[22] = Vector2(1,1) 
	
	UVs[14] = Vector2(0,0)
	UVs[10] = Vector2(0.5,0)
	UVs[9] = Vector2(0, 1) 
	UVs[13] = Vector2(0.5,1) 
	
	UVs[15] = Vector2(0,0)
	UVs[11] = Vector2(0.5,0)
	UVs[16] = Vector2(0, 1) 
	UVs[12] = Vector2(0.5,1) 
	
	
	var arr : Array = []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_INDEX]  = T
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_TEX_UV] = UVs 
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh = am
	
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = textura_cubo #Asignamos la textura
	mat.roughness = 0.15
	mat.metallic  = 0.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	material_override = mat
	
	 
	
	
	
