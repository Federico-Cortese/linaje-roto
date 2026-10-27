extends RefCounted

## Nombres y lugares de quienes dan misiones (para la lista de misiones).

const GIVERS: Dictionary = {
	"bautista": ["Bautista", "la taberna de Raíz Baja"],
	"mirta": ["Doña Mirta", "el almacén de Raíz Baja"],
	"orvan": ["Maese Orvan", "la forja de Raíz Baja"],
	"fen": ["Fen", "el rincón arcano de Raíz Baja"],
	"nilo": ["Nilo", "el callejón de Raíz Baja"],
	"guardia": ["el guardia", "la entrada este de Raíz Baja"],
	"aldeano": ["el aldeano", "Raíz Baja"],
	"aldeana": ["la aldeana", "Raíz Baja"],
	"ilse": ["Ilse", "su casa en el Pantano Lodazal"],
}

static func giver_name(id: String) -> String:
	return str(GIVERS.get(id, [id, ""])[0])

static func giver_place(id: String) -> String:
	return str(GIVERS.get(id, ["", "?"])[1])
