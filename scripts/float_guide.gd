extends "res://scripts/map_menu.gd"

const INK := Color("213a36")
const BRONZE := Color("82542b")
var _step := 0
var _tab := 0
var _panel_root: BoxContainer

# Each arrow uses coordinates from the 540 x 960 in-game capture, before cropping.
func _lesson(title: String, text: String, scene: String, top: int, arrows: Array) -> Dictionary:
	return {"title":title, "text":text, "scene":scene, "top":top, "arrows":arrows}


func _drag_lesson(scene: String) -> Dictionary:
	var step := _lesson(_t("Як працює фрикціон","Set the reel drag"),
		_t("Крутіть диск за годинниковою стрілкою, щоб затягнути фрикціон. Проти годинникової — щоб відпустити. Зелений край відповідає рівню 1, червоний — 10. Для точного кроку натисніть «+» або «−». Можна одночасно мотати другою рукою.",
		"Turn the dial clockwise to tighten the drag, anticlockwise to loosen it. Green is level 1 and red is level 10. Tap + or − for a single step. You can reel with your other thumb as you turn."),scene,471,[])
	step.turn = true
	return step


func _lessons() -> Array:
	return [
		_lesson(_t("Перша снасть", "Your first rig"),
			_t("Зберіть першу снасть у магазині. У «Поплавку» виберіть махову вудку, білий поплавець «Голка» й волосінь 0,14 мм. У «Спорядженні» купіть гачки №16 та 10 шматочків хліба. Усе за 0 монет. «Придбано» означає, що річ уже у вас.",
			"Build your first rig in the shop. Under Float, pick the whip pole, white stick float and 0.14 mm line. Under Gear, buy size 16 hooks and 10 pieces of bread. Each item costs 0 gold. Skip anything marked Purchased."), "shop",203,[[325,340,404,445]]),
		_lesson(_t("Перша риболовля", "Your first trip"),
			_t("Відкрийте «Снасті» й перевірте вудку, волосінь, поплавець та гачок. Якщо чогось бракує, виберіть потрібну річ із запасу. Почніть на Дніпрі. Світязь відкриється на рівні %d, а Тиса — на рівні %d.",
			"Open Tackle and check the rod, line, float and hook. Fill any empty slots from your inventory. Start on the Dnipro. Lake Svitiaz opens at level %d and the Tisza at level %d.") % [Loc.Economy.WATER_LEVELS.svitiaz, Loc.Economy.WATER_LEVELS.tisza], "shore",0,[[248,232,146,127]]),
		_lesson(_t("Наживка на гачку", "Bait the hook"),
			_t("Натисніть кнопку наживки й виберіть хліб. На нього клюють дрібна плітка й верховодка. Число поруч із назвою показує запас. Коли хліб закінчиться, купіть ще 10 шматочків за 0 монет у магазині.",
			"Tap the bait button and choose bread for small roach and bleak. The number beside the name shows how many pieces you have left. When you run out, buy another 10 for 0 gold in the shop."), "shore",630,[[263,717,120,853]]),
		_lesson(_t("Перед закидом", "Before casting"),
			_t("Щоб налаштувати закид, натисніть дві відстані біля лінійки. Нижче є кнопка для замішування прикормки. Обидві кнопки доступні, поки снасть у руках.",
			"Tap the two distances beside the ruler to set up your cast. The bucket below opens the groundbait menu. Both are available while your rig is in hand."), "shore",330,[[272,374,117,470],[303,615,186,561]]),
		_lesson(_t("Дальність і спуск", "Range and drop"),
			_t("Торкніться кнопки з двома відстанями. Угорі задайте дальність закиду 7 м, внизу — 0,4 м від поплавця до гачка. Так удень добре клює верховодка. Зміни діють одразу. Закрийте вікно хрестиком.",
			"Tap the button with two distances. Set the top slider to 7 m and the lower one to 0.4 m from float to hook. This works well for bleak by day. Changes apply instantly. Close with the × button."), "setup",327,[[266,458,338,494],[240,552,174,585]]),
		_lesson(_t("Як знайти дно", "Find the bottom"),
			_t("Купіть карту глибин водойми й відкрийте її у щоденнику. Проведіть убік і торкніться точки. На Дніпрі за 7 м від берега дно на 2,3 м. Для донної риби виставте спуск близько 2,3 м.",
			"Buy the depth chart for this water and open it in the journal. Swipe sideways and tap a point. On the Dnipro the water is 2.3 m deep at 7 m. Try a drop close to 2.3 m for bottom feeders."), "chart",362,[[284,447,191,502]]),
		_lesson(_t("Замішування корму", "Mix groundbait"),
			_t("Цей крок можна пропустити. У «Спорядженні» купіть відро в «Аксесуарах» і суміш у «Прикормці». Перед закидом натисніть «Прикормка», виберіть суміш і замісіть її. Зробіть пальцем три кола, додайте воду й зробіть ще п’ять. Вийде шість кульок.",
			"Optional step. In Gear, buy a bucket under Accessories and a mix under Groundbait. Before casting, tap Groundbait, pick a mix and start mixing. Stir for three circles, tap Add water, then stir for five more. One bag makes six balls."), "mix",270,[[142,455,223,341]]),
		_lesson(_t("Закидання", "Make a cast"),
			_t("Натисніть «Закинути» й дочекайтеся, поки поплавець стане вертикально. Щоб витягти снасть без клювання, натисніть «Підсікти». Кожен закид із хлібом або тістом витрачає один шматочок.",
			"Tap Cast and wait for the float to settle upright. To retrieve without a bite, tap Strike. Each cast with bread or dough uses one piece."), "shore",630,[[252,734,393,851]]),
		_lesson(_t("Підгодуйте точку", "Feed the spot"),
			_t("Коли поплавець у воді, натисніть «Кинути». Корм діє 90 секунд у межах 5 м від точки, найкраще в центрі. Закидайте знову в те саме місце. Суміш «Лящ» найкраще приваблює ляща, а окуня не приваблює.",
			"With the float in the water, tap Throw. The spot lasts 90 seconds and works up to 5 m away, strongest in the centre. Recast nearby. Bream mix especially attracts bream. Perch get no bonus."), "water",393,[[278,451,187,555]]),
		_lesson(_t("Поплавець лежить", "Float lying flat"),
			_t("Якщо поплавець лежить на боці після закиду, спуск завеликий. Витягніть снасть і зменшуйте його на кілька поділок за раз. Якщо зайвих 30 см або більше, клювання не буде.",
			"If the float stays on its side after casting, the drop is too long. Retrieve and shorten the drop a few steps at a time until the float stands up. An excess of 30 cm or more stops all bites."), "flat",36,[[205,274,378,218]]),
		_lesson(_t("Час підсікати", "Time to strike"),
			_t("Стежте за збільшеним поплавцем. Дочекайтеся занурення і напису «Клює!» та одразу натисніть «Підсікти». Якщо запізнитися, риба може з’їсти наживку. Тоді витягніть снасть і закиньте знову.",
			"Watch the magnified float. When it dips and the Bite! prompt appears, tap Strike immediately. If you miss the strike, the fish may take your bait. Retrieve the bare hook and cast again."), "bite",630,[[164,695,249,797],[479,730,421,852]]),
		_lesson(_t("Тягніть між ривками", "Pull between runs"),
			_t("Затисніть круглу кнопку й ведіть угору, щоб тягнути сильніше. На маховій вудці ви підтягуєте рибу, на болонській — мотаєте котушку. Якщо риба рвонула, послабте натяг. Потім знову підтягніть.",
			"Hold the round button and slide it up for a stronger pull. A pole pulls directly, while a Bolognese rod uses the reel shown here. Ease off when the fish runs and pull again as it slows."), "fight",630,[[287,914,351,757]]),
		_lesson(_t("Бережіть волосінь", "Protect your line"),
			_t("Стрілка йде в червону зону — послабте тягу, інакше волосінь обірветься й гачок зникне. На снасті з котушкою послабте фрикціон круглим регулятором. Надто слабкий фрикціон або тривала пауза загрожують сходом.",
			"If the needle enters red, ease off or the line can snap and cost you a hook. If you have a reel, turn its drag dial anticlockwise. Drag set too low or a long pause with a slack line can let the fish escape."), "fight",60,[[470,270,375,151]]),
		_drag_lesson("fight"),
		_lesson(_t("Підсак біля берега", "Land the fish"),
			_t("Риба легша за 1 кг виходить на берег автоматично, якщо підтягнути її впритул. Для риби від 1 кг потрібен підсак. Підведіть її на 1,8 м або ближче й натисніть підсак, коли він засвітиться.",
			"Pull fish under 1 kg close to shore to land them automatically. For fish of 1 kg or more, bring them within 1.8 m and tap the landing net when it lights up. A small net is enough for the current float catches."), "fight",630,[[223,738,98,854]]),
		_lesson(_t("Залишити чи відпустити", "Keep or release"),
			_t("Залиште рибу в садку для продажу або відпустіть її за додатковий досвід. Відпустити можна й із садка. Щоденник збереже ваш рекорд, а зірка позначить трофей.",
			"Keep the fish to sell at the market or release it for extra XP. You can also release a fish from your keepnet. The journal saves your best weight either way. A star marks a trophy."), "catch",490,[[81,796,147,728],[439,796,382,728]])
	]


func _feeder_lessons() -> Array:
	return [
		_lesson(_t("Перший фідер","Your first feeder"),
			_t("У магазині відкрийте «Фідер». Для ляща візьміть Aero 100, котушку 5000 або 6000, шнур 0,12 мм і годівницю 50 г. У «Спорядженні» купіть повідець №10, рогачик і відро з «Аксесуарів», суміш «Лящ», черв’яка та підсак.",
			"Open Feeder in the shop. For bream try the Aero 100, a 5000 or 6000 reel, 0.12 mm braid and a 50 g cage. Under Gear, pick up a #10 hooklength, a bankstick and bucket from Accessories, Bream mix, worms and a landing net."),"fd_shop",124,[[317,150,275,198],[330,406,404,351]]),
		_lesson(_t("Готові повідці","Ready-tied hooks"),
			_t("Оберіть «Спорядження» → «Повідці з гачком». На пачці є номер гачка й діаметр волосіні. Поруч вказано довжину, міцність і види риб. Після обриву автоматично ставиться наступний повідець із пачки.",
			"Open Gear → Hooklengths. Check the hook size and line diameter on the packet. The card lists length, strength and target fish. A snap costs one hooklength. A spare is fitted automatically until you run out."),"fd_leader",183,[[364,212,316,255],[167,375,105,429]]),
		_lesson(_t("Купіть рогачик","Buy a bankstick"),
			_t("Один рогачик підходить для обох вудилищ. Купіть його в магазині в розділі «Спорядження» → «Аксесуари» або тут, у «Моїх снастях», за 32 монети. Без нього ви не зможете закинути донну снасть.",
			"One bankstick fits both rods. Buy it once for 32 coins in the shop under Gear → Accessories or here in My tackle. You need it to cast with either bottom rod."),"fd_fork",94,[[314,389,389,343]]),
		_lesson(_t("Збірка на березі","Set up on the bank"),
			_t("На карті або на березі відкрийте снасті й оберіть «Фідер». Натисніть «Зібрати з наявного» або виберіть вудилище й додайте чотири сумісні деталі вручну. Коли побачите 6 / 6, збережіть комплект.",
			"Open Tackle on the map or My tackle on the bank. Choose Feeder. Tap Assemble from my gear or pick a rod and fit its four matching parts yourself. Save the rig when the counter reaches 6 / 6."),"fd_assemble",94,[[306,156,380,184],[127,425,184,383]]),
		_lesson(_t("Дальність і течія","Range and current"),
			_t("Натисніть відстань на екрані. На Дніпрі почніть із 22 м. Снасть сама опуститься на дно. Карта глибин відкриває глибину в точці лову. Якщо течія зносить годівницю, спробуйте модель із зачепами 75 г.",
			"Tap the distance on the bank. Try 22 m on the Dnipro. The rig sinks to the bed on its own. A depth chart reveals the depth at your spot. If the current moves the cage, try the 75 g gripper."),"fd_setup",239,[[314,334,209,403],[400,531,287,502]]),
		_lesson(_t("Гнучка вершинка","Read the tip"),
			_t("Виберіть м’яку зелену вершинку 1,5 oz для тихої води, помаранчеву 2 oz для помірної течії або червону 3 oz для швидкої. Цифра в oz означає жорсткість вершинки. Тест вудилища залишається 100 г.",
			"Choose green 1.5 oz for still water, orange 2 oz for gentle current or red 3 oz for fast water. The ounce rating describes tip stiffness. Your rod’s casting limit stays at 100 g."),"fd_setup",375,[[358,533,285,586]]),
		_lesson(_t("Суміш у відрі","Mix a bag"),
			_t("Виберіть черв’яка на гачок. Відкрийте «Прикормка», натисніть «Замішати» й зробіть пальцем три кола. Додайте воду й зробіть ще п’ять. Із пачки отримаєте кілограм готової суміші.",
			"Put a worm on the hook. Open Groundbait, tap Mix and make three circles with your finger. Add water and stir for five more circles. A bag gives you a kilogram of prepared mix."),"mix",270,[[142,455,223,341]]),
		_lesson(_t("Набийте годівницю","Fill the cage"),
			_t("Натисніть «До годівниці», потім «Набити». Кошики 30, 50 і 75 г вміщують 15, 20 і 25 г суміші. На малюнку 50 + 20 = 70 г. Порція спишеться при закиді. Із 1 кг вийде 50 таких закидів.",
			"Tap Fill the feeder, then Pack. The 30, 50 and 75 g cages take 15, 20 and 25 g of mix. Here 50 + 20 = 70 g. The portion is used when you cast. A full kilogram gives 50 casts with this cage."),"fd_load",359,[[404,483,329,550],[82,526,160,590]]),
		_lesson(_t("Після закиду","Rest the rod"),
			_t("Натисніть «Закинути». Вудилище саме ляже на рогачик, а руків’я опуститься на берег. Вудилище можна взяти в руки й покласти назад. Дзвінок не обов’язковий. Якщо купили його, натисніть «Причепити».",
			"Tap Cast. The rod settles onto the bankstick and the handle comes to rest on the ground. Use Lift rod and Rest rod to move it. Bells are optional. If you bought them, tap Clip bell after casting."),"fd_ground",540,[[242,632,173,694],[460,748,356,831]]),
		_lesson(_t("На дні","On the bottom"),
			_t("Зачекайте, поки снасть опуститься на дно. На екрані з’явиться відстань. Від цієї миті працює прикормка. На течії кошик може знести ближче до берега. Перед наступним закидом набийте його знову.",
			"Wait for the rig to settle and check the distance shown at the bottom of the screen. The feed starts working now. Current can move the cage toward the bank. Pack it again before the next cast."),"fd_water",535,[[235,727,151,806]]),
		_lesson(_t("Тримайте точку","Build a feeding spot"),
			_t("Корм працює до 90 с у радіусі 5 м. Закидайте на ту саму відстань, щоб підсилити пляму. Вибирайте суміш під потрібну рибу. Окунь і сом не отримують бонусу від жодної суміші.",
			"Feed lasts up to 90 seconds within 5 m of the landing spot. Recast to the same mark to build the spot up. Pick a mix for your target fish. No mix increases perch or wels bite chances."),"fd_rest",346,[[331,440,409,533]]),
		_lesson(_t("Розпізнайте клювання","Spot the bite"),
			_t("Після перших легких дотиків зачекайте. Риба тягне від берега — вершинка гнеться до води. Рушила на вас — вершинка випростується, шнур провисне. В обох випадках натисніть «Підсікти», щойно з’явиться підказка.",
			"Wait through the first taps. A fish pulling away bends the tip down toward the water. If it comes towards you, the tip springs back and the braid goes slack. Strike when the prompt appears for either signal."),"fd_take",260,[[192,357,279,431]]),
		_lesson(_t("Підсікання","Strike or retrieve"),
			_t("Коли з’явиться підказка, одразу підсікайте. Вудилище автоматично підніметься з рогачика. Якщо риба з’їла наживку, натисніть «Вимотати». Натисніть ще раз для режиму «Швидко». Наступне натискання поверне звичайну швидкість.",
			"Strike within a few seconds. The rod automatically lifts off the rest. If the fish takes your bait, tap Retrieve to bring the bare hook back. Tap again for Fast mode. Tap once more to return to normal speed."),"fd_take",630,[[260,711,373,853]]),
		_lesson(_t("Котушка і фрикціон","Reel and drag"),
			_t("Тримайте «Мотати» й ведіть кнопку вгору. На ривках послаблюйте фрикціон, між ними підмотуйте. Не тримайте стрілку в червоному. За оберт котушка 5000 вибирає 80 см, котушка 6000 — 86 см.",
			"Hold Reel and slide the button up. Ease the drag during runs and wind between them. Keep the needle out of red. The 5000 picks up 80 cm per turn, the 6000 picks up 86 cm."),"fd_fight",596,[[353,813,411,742]]),
		_drag_lesson("fd_fight"),
		_lesson(_t("Візьміть підсак","Use the landing net"),
			_t("Для риби від 1 кг потрібен підсак, а від 10 кг — великий. На відстані 1,8 м або ближче натисніть підсак, коли кнопка засвітиться. Перевірте, чи вистачить місця в садку.",
			"Fish from 1 kg need a landing net. Use the large one from 10 kg up. Bring the fish within 1.8 m and tap the net when it lights up. Check that you have room in your keepnet."),"fd_scoop",630,[[229,686,110,807]]),
		_lesson(_t("Де взяти живця","Get live bait"),
			_t("Купіть живця в магазині або спіймайте на поплавок верховодку до 100 г включно. Виберіть «На живця» під час огляду улову або в садку. Вага цієї рибки враховується під час закиду.",
			"Buy live bait, or catch a bleak weighing up to 100 g with a float. Tap Use as live bait on the catch screen or in your keepnet. Its weight counts towards the casting limit."),"fd_bleak",433,[[488,542,416,626]]),
		_lesson(_t("На сома","Target wels"),
			_t("Уночі на Дніпрі спробуйте 54 м. На Aero поставте ковзне грузило 60 г і повідець №2 чи №2/0 з живцем. Для великого сома зберіть Wels 300, котушку 10000, шнур 0,40 мм, силовий №4/0 або №5/0 та грузило 150 г. Корм не потрібен.",
			"Try 54 m on the Dnipro at night. Fit the Aero with a 60 g running lead, #2 or #2/0 hooklength and a minnow. For large wels use Wels 300, a 10000 reel, 0.40 mm braid, heavy #4/0 or #5/0 and a 150 g lead. No feed needed."),"fd_night",362,[[127,502,222,435],[125,565,224,603]])
	]


func _ready() -> void:
	_show(0)


func _show(tab: int) -> void:
	if _tab != tab:
		_tab = tab
		_step = 0
	if _panel_root:
		_panel_root.hide()
		_panel_root.queue_free()
	_panel_root = _box(self,false,20)
	_panel_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var tabs := _box(_panel_root,true,12)
	var titles := [_t("Поплавок","Float"),_t("Фідер","Feeder"),_t("Спінінг","Spinning")]
	for i in titles.size():
		var button := _button(tabs,titles[i],_show.bind(i),tab==i)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.name = "tab"+str(i)
	if tab == 2:
		var soon := _label(_panel_root,titles[tab]+"  ·  "+_t("Незабаром","Coming soon"),43,BRONZE,true)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.size_flags_vertical = SIZE_EXPAND_FILL
		return
	var steps := _feeder_lessons() if _tab==1 else _lessons()
	var lesson: Dictionary = steps[_step]
	var heading := _box(_panel_root,true)
	_label(heading,lesson.title,45,INK,true).size_flags_horizontal = SIZE_EXPAND_FILL
	_label(heading,"%02d / %02d" % [_step+1,steps.size()],33,BRONZE,true)
	var shot := AtlasTexture.new()
	shot.atlas = load("res://assets/guide/%s_%s.webp" % [Loc.language,lesson.scene])
	shot.region = Rect2(0,lesson.top,540,330)
	shot.filter_clip = true
	var picture := _image(_panel(_panel_root,NAVY,EDGE,6,6),shot,0,550)
	picture.draw.connect(_arrows.bind(picture,lesson))
	var text := _label(_panel_root,lesson.text,39,INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = SIZE_EXPAND_FILL
	text.add_theme_constant_override("line_spacing",8)
	var nav := _box(_panel_root,true,18)
	var prev := _button(nav,"‹  "+_t("Назад","Back"),_move.bind(-1))
	prev.name = "previous"
	prev.size_flags_horizontal = SIZE_EXPAND_FILL
	var last := _step+1 == steps.size()
	var next := _button(nav,_t("Готово","Done") if last else _t("Далі","Next")+"  ›",_move.bind(1),true)
	next.name = "next"
	next.size_flags_horizontal = SIZE_EXPAND_FILL


func _move(delta: int) -> void:
	var target := _step + delta
	var total := _feeder_lessons().size() if _tab==1 else _lessons().size()
	if target < 0 or target >= total:
		closed.emit()
		return
	_step = target
	_show(_tab)


func _arrows(picture: TextureRect, lesson: Dictionary) -> void:
	var scale_factor := minf(picture.size.x/540.,picture.size.y/330.)
	var origin := picture.size*.5 - Vector2(270,165+lesson.top)*scale_factor
	picture.draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	var arcs := []
	if lesson.has("turn"):
		var center := Vector2(71.5,650.)
		var arc := PackedVector2Array()
		for i in 45:
			arc.append(center+Vector2.from_angle(lerpf(-2.39,-.06,i/44.))*82.)
		arcs.append(arc)
	for a in lesson.arrows:
		arcs.append(PackedVector2Array([Vector2(a[0],a[1]),Vector2(a[2],a[3])]))
	for path in arcs:
		var start: Vector2 = path[0]
		var target: Vector2 = path[-1]
		var dir: Vector2 = path[-2].direction_to(target)
		for border in [true,false]:
			var color := NAVY if border else Color("ffce52")
			var tip := target + dir*(5 if border else 0)
			var base := target - dir*(30 if border else 26)
			var wing := dir.orthogonal()*(18 if border else 13)
			var shaft: PackedVector2Array = path.duplicate()
			while shaft.size()>2 and shaft[-2].distance_to(target)<30.: shaft.resize(shaft.size()-1)
			shaft[-1] = base+dir*5.
			picture.draw_polyline(shaft,color,14 if border else 8,true)
			picture.draw_circle(start,7 if border else 4,color,true,-1,true)
			picture.draw_colored_polygon(PackedVector2Array([tip,base+wing,base-wing]),color)
