extends RefCounted
# Appuis en millimètres dans la pose de repos. Voir work/chutes/calibrer.py.
const PIEDS := {
	"cerf": [
		[Vector3(179,11,207),Vector3(178,8,213),Vector3(187,6,273),Vector3(277,7,276),Vector3(270,64,200),Vector3(281,8,217)],
		[Vector3(-136,7,418),Vector3(-69,76,366),Vector3(-124,76,364),Vector3(-88,6,426),Vector3(-47,8,340),Vector3(-41,34,328),Vector3(-154,5,389),Vector3(-103,76,255),Vector3(-76,74,262)],
		[Vector3(365,8,-738),Vector3(377,8,-764),Vector3(357,10,-837),Vector3(295,8,-739),Vector3(273,11,-810),Vector3(275,27,-831),Vector3(270,27,-817)],
		[Vector3(36,6,-469),Vector3(51,7,-514),Vector3(17,59,-494),Vector3(-39,6,-465),Vector3(-35,26,-578),Vector3(1,51,-583)],
	],
	"loup": [
		[Vector3(107,14,420),Vector3(57,26,432),Vector3(29,59,354),Vector3(112,52,364),Vector3(22,46,347),Vector3(130,15,378),Vector3(24,5,369),Vector3(97,6,309),Vector3(44,55,298)],
		[Vector3(-139,29,426),Vector3(-195,9,429),Vector3(-119,53,380),Vector3(-115,22,392),Vector3(-115,5,366),Vector3(-121,17,334),Vector3(-215,11,380),Vector3(-215,44,353),Vector3(-190,8,313)],
		[Vector3(188,18,-301),Vector3(105,52,-361),Vector3(208,9,-348),Vector3(204,1,-365),Vector3(203,37,-373),Vector3(192,11,-398),Vector3(105,9,-317),Vector3(120,5,-402),Vector3(101,1,-351)],
		[Vector3(-125,29,-272),Vector3(-184,14,-278),Vector3(-109,51,-339),Vector3(-106,16,-297),Vector3(-122,6,-371),Vector3(-189,12,-383),Vector3(-210,13,-320),Vector3(-204,37,-359)],
	],
	"sanglier": [
		[Vector3(-89,74,207),Vector3(-149,74,207),Vector3(-150,0,249),Vector3(-88,0,249),Vector3(-146,9,285),Vector3(-154,24,247),Vector3(-148,74,162),Vector3(-92,9,285),Vector3(-84,24,247),Vector3(-90,72,165)],
		[Vector3(149,74,207),Vector3(89,74,207),Vector3(88,0,249),Vector3(150,0,249),Vector3(92,9,285),Vector3(84,24,247),Vector3(90,74,162),Vector3(146,9,285),Vector3(154,24,247),Vector3(148,72,165)],
		[Vector3(-150,0,-455),Vector3(-88,0,-455),Vector3(-146,9,-419),Vector3(-154,24,-457),Vector3(-148,74,-542),Vector3(-92,9,-419),Vector3(-84,24,-457),Vector3(-90,72,-539)],
		[Vector3(88,0,-455),Vector3(150,0,-455),Vector3(92,9,-419),Vector3(84,24,-457),Vector3(90,74,-542),Vector3(146,9,-419),Vector3(154,24,-457),Vector3(148,72,-539)],
	],
	"renard": [
		[Vector3(157,48,236),Vector3(150,10,220),Vector3(149,28,276),Vector3(156,11,253),Vector3(104,23,296),Vector3(87,11,273),Vector3(108,12,207),Vector3(87,45,258)],
		[Vector3(295,19,278),Vector3(300,23,260),Vector3(298,26,204),Vector3(308,10,231),Vector3(244,33,266),Vector3(237,9,208),Vector3(231,11,248)],
		[Vector3(27,25,-138),Vector3(56,10,-191),Vector3(-13,40,-180),Vector3(-20,15,-178),Vector3(-15,7,-181),Vector3(7,17,-138),Vector3(34,44,-190),Vector3(18,44,-258)],
		[Vector3(262,31,-221),Vector3(261,26,-213),Vector3(263,10,-240),Vector3(245,8,-270),Vector3(185,19,-236),Vector3(191,9,-268)],
	],
	"lievre": [
		[Vector3(-20,23,111),Vector3(-48,23,111),Vector3(-42,23,94),Vector3(-26,23,94),Vector3(-18,17,127),Vector3(-50,17,127),Vector3(-29,12,170),Vector3(-39,12,170),Vector3(-21,4,136),Vector3(-47,4,136)],
		[Vector3(48,23,111),Vector3(20,23,111),Vector3(26,23,94),Vector3(42,23,94),Vector3(50,17,127),Vector3(18,17,127),Vector3(39,12,170),Vector3(29,12,170),Vector3(47,4,136),Vector3(21,4,136)],
		[Vector3(-28,24,-88),Vector3(-60,24,-88),Vector3(-27,13,-52),Vector3(-61,13,-52),Vector3(-49,13,-116),Vector3(-39,13,-116),Vector3(-39,8,16),Vector3(-49,8,16),Vector3(-30,3,-50),Vector3(-58,3,-50)],
		[Vector3(60,24,-88),Vector3(28,24,-88),Vector3(61,13,-52),Vector3(27,13,-52),Vector3(39,13,-116),Vector3(49,13,-116),Vector3(49,8,16),Vector3(39,8,16),Vector3(58,3,-50),Vector3(30,3,-50)],
	],
}
