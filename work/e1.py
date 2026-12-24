from ed import ed
ed('scripts/glisse_corps.gd',
('## l\'intérieur du virage, le buste reste face à la pente, les bras équilibrent.\n','## l\'intérieur du virage, le buste reste face à la pente, les bras équilibrent.\n## Réglé sur la mesure d\'une skieuse de slalom filmée en course : genou extérieur vers 145°, intérieur vers 70°,\n## jambes couchées jusqu\'à 55° sous un buste qui n\'en penche que 30, mains à 85 cm l\'une de l\'autre.\n'),
('* 1.25, -.86, .86)','* 1.38, -.96, .96)'),
('else .17 + .16 * vk + .10 * absf(pli)','else .30 + .16 * vk + .20 * absf(pli) + .014 * sin(t * 21.) * vk'),
('recherche - minf(dpli * .055, .13)','recherche - minf(dpli * .075, .21)'),
('s * (.125 + .13 * chasse + .05 * montee + .03 * absf(pli)) + dv * (.075 * s * -pli * 1.2','s * (.150 + .11 * chasse + .05 * montee + .055 * absf(pli)) + dv * (.15 * s * -pli'),
('h.jambe * (.955 - .13 * absf(pli))','h.jambe * (.955 - .20 * absf(pli))'),
('Quaternion(Vector3.BACK, -pli * .50) * Quaternion(Vector3.RIGHT, .16 + .40 * plie)','Quaternion(Vector3.BACK, -pli * .44) * Quaternion(Vector3.RIGHT, .16 + .40 * plie)'),
('Quaternion(Vector3.UP, clampf(face * 1.4, -.8, .8))','Quaternion(Vector3.UP, clampf(face * 1.4 + tourne * .20, -.85, .85)) * Quaternion(Vector3.BACK, -pli * .10)'),
('Vector3((.31 + .05 * vk) * s, -.31 - pli * s * .15, .43) + fr','Vector3((.385 + .05 * vk) * s, -.27 - pli * s * .20, .37 + .10 * maxf(0., pli * s)) + fr'),
('var dir := Vector3(.13 * s, -.74, -.66 - .5 * vk)','var dir := Vector3((.46 + .16 * vk) * s, -.62, -.58 - .34 * vk)'),
('h.saisir(cc, m, -dir, Vector3(-.42 * s, -.12, .90))','h.saisir(cc, m, -dir, Vector3(-.30 * s, -.12, .94))'))
