public static var instant:Bool = false;

var warm = null;
var elapsedTotal:Float = 0;
var fadingOut:Bool = false;
var finished:Bool = false;
var uiBuilt:Bool = false;

// 界面件
var bg = null;
var bgDim = null;
var logo = null;
var botBorder = [];
var botBorderW:Float = 0;
var barBG = null;
var barFill = null;
var barTip = null;
var shimmer = null;
var glow = null;
var glow2 = null;
var shownP:Float = 0;
var barW:Float = 0;
var barH:Float = 8;

function postCreate(e)
{
	// 开了「进歌前加载」：只有真正进打歌那一次才由本脚本接管（加载界面）。
	// 其它界面切换（主菜单↔选歌、设置、结算……）一律不碰，直接用引擎自带的黑场，
	// 免得每次加载新界面都冒一个丘比出来。
	if (Options.preloadAssets && !enterPlayState)
		return;

	blackSpr.y = 0;
	blackSpr.scrollFactor.set(0, 0);
	allowSkip = false;
	transitionCamera.flipY = false;
	transitionTween.cancel();

	kyubey_spr = new FunkinSprite().loadSprite(Paths.image("ui/common/KYUBEYRUN"));
	kyubey_spr.addAnim('run', 'kyubey run instance 1', 24, true, true);
	kyubey_spr.setPosition((FlxG.width - (kyubey_spr.width / 2)) * 0.90, (FlxG.height - (kyubey_spr.height / 2)) * 0.90);
	kyubey_spr.scrollFactor.set(0.0, 0.0);
	add(kyubey_spr);
	kyubey_spr.playAnim('run');

	if (!e.transOut)
	{
		// 开了「进歌前加载」：进场这一下只留一帧黑场，不再演丘比。
		// 不用再做「跳过转场」那种把整条转场链掐掉的激进操作——那会让 PlayState 在没有转场镜头盖着的情况下
		// 直接建出来，帧缓存的清理时机也跟着变，容易在进歌那一下出问题。
		if (Options.preloadAssets)
		{
			kyubey_spr.alpha = 0;
			blackSpr.alpha = 1.0;
			new FlxTimer().start(0.02, function(tmr:FlxTimer) { finish(); });
			return;
		}

		blackSpr.alpha = 1.0;
		kyubey_spr.alpha = 1.0;
		FlxTween.tween(blackSpr, {alpha: 0.0}, 0.25, {ease: FlxEase.sineIn});
		FlxTween.tween(kyubey_spr, {x: kyubey_spr.x + 250, alpha: 0.0}, 0.5, {ease: FlxEase.sineIn});
		new FlxTimer().start(0.75, function(tmr:FlxTimer)
		{
			finish();
		});
		return;
	}

	// 设置里关掉预加载：保持原来的固定时长，只做黑场
	if (!Options.preloadAssets)
	{
		blackSpr.alpha = 1.0;
		kyubey_spr.alpha = 1.0;
		FlxTween.tween(kyubey_spr, {x: kyubey_spr.x + 250, alpha: 0.0}, 0.5, {ease: FlxEase.sineIn});
		FlxTween.tween(blackSpr, {alpha: 0.0}, 0.25, {ease: FlxEase.sineIn});
		new FlxTimer().start(0.75, function(tmr:FlxTimer)
		{
			finished = true;
			finish();
		});
		return;
	}

	buildLoadingUI();

	warm = new AssetWarmup(AssetWarmup.forSong());

	if (instant || warm.getTotal() == 0)
		startFadeOut();
}

// 全部用模组现有素材：主菜单背景图 + 底部花边 + 主菜单 logo + 丘比跑
function buildLoadingUI()
{
	var sw:Float = FlxG.width;
	var sh:Float = FlxG.height;

	// 背景：主菜单那张圆点底图，压暗 + 慢慢放大
	bg = new FlxSprite(0, 0).loadGraphic(Paths.image('ui/common/background'));
	bg.setGraphicSize(Math.round(sw * 1.06), Math.round(sh * 1.06));
	bg.updateHitbox();
	bg.screenCenter();
	bg.scrollFactor.set(0, 0);
	bg.color = 0xFF4A4A4A;
	bg.alpha = 0.55;
	add(bg);

	bgDim = new FlxSprite(0, 0).makeGraphic(1, 1, 0xFF000000);
	bgDim.setGraphicSize(Math.round(sw), Math.round(sh));
	bgDim.updateHitbox();
	bgDim.screenCenter();
	bgDim.scrollFactor.set(0, 0);
	bgDim.alpha = 0.55;
	add(bgDim);

	// 右上角 logo（主菜单那张），淡入
	logo = new FlxSprite(0, 0).loadGraphic(Paths.image('ui/main/logo'));
	logo.setGraphicSize(Math.round(sw * 0.22), 0);
	logo.updateHitbox();
	logo.setPosition(sw * 0.72, sh * 0.12);
	logo.scrollFactor.set(0, 0);
	logo.alpha = 0;
	logo.antialiasing = true;
	add(logo);
	FlxTween.tween(logo, {alpha: 0.85}, 0.5, {ease: FlxEase.sineOut});

	// 底部花边：ui/common/border 横排一长条，整体往右慢慢滚（脚本里没有 FlxBackdrop，手动铺）
	var stripeW:Float = Math.round(sh * 0.045 * 30 / 101);
	var x:Float = 0;
	while (x <= sw + stripeW)
	{
		var stripe = new FlxSprite(x, sh - Math.round(sh * 0.045)).loadGraphic(Paths.image('ui/common/border'));
		stripe.setGraphicSize(Math.round(stripeW), Math.round(sh * 0.045));
		stripe.updateHitbox();
		stripe.scrollFactor.set(0, 0);
		stripe.alpha = 0.75;
		add(stripe);
		botBorder.push(stripe);
		x += stripeW;
	}
	botBorderW = stripeW;

	// 丘比挪到右侧偏上，给进度条腾位置，并加一层粉色残影
	kyubey_spr.setPosition(sw * 0.74, sh * 0.46);
	kyubey_spr.animation.frameRate = 20;

	glow = new FlxSprite();
	glow.frames = kyubey_spr.frames;
	glow.frame = kyubey_spr.frame;
	glow.scrollFactor.set(0, 0);
	glow.color = 0xFFE45C8C;
	glow.alpha = 0.28;
	glow.scale.set(kyubey_spr.scale.x, kyubey_spr.scale.y);
	add(glow);
	glow.animation.play('run');

	glow2 = new FlxSprite();
	glow2.frames = kyubey_spr.frames;
	glow2.frame = kyubey_spr.frame;
	glow2.scrollFactor.set(0, 0);
	glow2.color = 0xFFB03A78;
	glow2.alpha = 0.14;
	glow2.scale.set(kyubey_spr.scale.x * 0.95, kyubey_spr.scale.y * 0.95);
	add(glow2);
	glow2.animation.play('run');

	// 进度条：深底 + 粉填充 + 右端亮点 + 一道扫光
	barW = sw * 0.6;
	barBG = new FlxSprite(0, 0).makeGraphic(Math.round(barW), Math.round(barH), 0xFF141018);
	barBG.screenCenter();
	barBG.y = sh * 0.80;
	barBG.scrollFactor.set(0, 0);
	barBG.alpha = 0.9;
	add(barBG);

	barFill = new FlxSprite(barBG.x, barBG.y).makeGraphic(Math.round(barW), Math.round(barH), 0xFFE45C8C);
	barFill.scrollFactor.set(0, 0);
	barFill.scale.x = 0.001;
	add(barFill);

	barTip = new FlxSprite(barBG.x, barBG.y - 3).makeGraphic(4, Math.round(barH) + 6, 0xFFFFFFFF);
	barTip.scrollFactor.set(0, 0);
	barTip.alpha = 0.9;
	add(barTip);

	shimmer = new FlxSprite(barBG.x, barBG.y).makeGraphic(70, Math.round(barH), 0xFFFFFFFF);
	shimmer.scrollFactor.set(0, 0);
	shimmer.alpha = 0.22;
	add(shimmer);

	// 统一淡入，别一帧全蹦出来
	bg.alpha = 0;
	bgDim.alpha = 0;
	for (st in botBorder) st.alpha = 0;
	kyubey_spr.alpha = 0;
	glow.alpha = 0;
	glow2.alpha = 0;
	barBG.alpha = 0;
	barFill.alpha = 0;
	barTip.alpha = 0;
	shimmer.alpha = 0;
	FlxTween.tween(bg, {alpha: 0.55}, 0.45, {ease: FlxEase.sineOut});
	FlxTween.tween(bgDim, {alpha: 0.55}, 0.45, {ease: FlxEase.sineOut});
	for (st in botBorder) FlxTween.tween(st, {alpha: 0.75}, 0.5, {ease: FlxEase.sineOut});
	FlxTween.tween(kyubey_spr, {alpha: 1.0}, 0.35, {ease: FlxEase.sineOut});
	FlxTween.tween(barBG, {alpha: 0.9}, 0.4, {ease: FlxEase.sineOut});
	FlxTween.tween(barFill, {alpha: 1.0}, 0.4, {ease: FlxEase.sineOut});
	FlxTween.tween(barTip, {alpha: 0.9}, 0.4, {ease: FlxEase.sineOut});
	FlxTween.tween(shimmer, {alpha: 0.22}, 0.4, {ease: FlxEase.sineOut});

	uiBuilt = true;
}

function update(elapsed:Float)
{
	if (finished || warm == null || fadingOut) return;

	elapsedTotal += elapsed;

	// 每帧最多解两张，别一帧卡死
	var guard:Int = 0;
	while (!warm.isDone() && guard < 2)
	{
		warm.step();
		guard++;
	}

	var p:Float = warm.getProgress();
	if (p < 0.001) p = 0.001;

	if (uiBuilt)
	{
		// 底部花边整条往右滚，出屏就绕回来
		var span:Float = botBorderW * botBorder.length;
		for (st in botBorder)
		{
			st.x += 90 * elapsed;
			if (st.x > FlxG.width) st.x -= span;
		}

		// 进度条平滑追上去，别一帧跳到底
		shownP += (p - shownP) * Math.min(1, elapsed * 10);

		barFill.scale.x = shownP;
		barTip.x = barBG.x + barW * shownP - 2;
		barTip.alpha = 0.55 + 0.45 * Math.abs(Math.sin(elapsedTotal * 6));

		var filled:Float = barW * shownP;
		if (filled > 90)
			shimmer.x = barBG.x + (elapsedTotal * 260) % (filled - 70);
		else
			shimmer.x = barBG.x;

		// 进度越高，丘比跑得越快、残影更亮
		kyubey_spr.animation.frameRate = 20 + p * 26;
		kyubey_spr.x = FlxG.width * 0.74 + Math.sin(elapsedTotal * 2.2) * 8;
		kyubey_spr.y = FlxG.height * 0.46 + Math.cos(elapsedTotal * 2.6) * 5;
		if (glow != null)
		{
			glow.frame = kyubey_spr.frame;
			glow.setPosition(kyubey_spr.x - 34, kyubey_spr.y + 6);
			glow.alpha = 0.22 + p * 0.28;
		}
		if (glow2 != null)
		{
			glow2.frame = kyubey_spr.frame;
			glow2.setPosition(kyubey_spr.x - 66, kyubey_spr.y + 12);
			glow2.alpha = 0.1 + p * 0.16;
		}
	}

	if ((warm.isDone() && elapsedTotal > 0.7) || elapsedTotal > 6.0)
		startFadeOut();
}

function startFadeOut()
{
	if (fadingOut || finished) return;
	fadingOut = true;

	if (uiBuilt)
	{
		FlxTween.tween(barBG, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
		FlxTween.tween(barFill, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
		FlxTween.tween(barTip, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
		FlxTween.tween(shimmer, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
		FlxTween.tween(logo, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
		FlxTween.tween(bg, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
		FlxTween.tween(bgDim, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
		for (st in botBorder) FlxTween.tween(st, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
		FlxTween.tween(glow, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
		FlxTween.tween(glow2, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
	}

	// 丘比收尾：往右冲出去
	FlxTween.tween(kyubey_spr, {x: kyubey_spr.x + 180}, 0.3, {ease: FlxEase.sineIn});

	FlxTween.tween(blackSpr, {alpha: 0.0}, 0.28, {
		ease: FlxEase.sineIn,
		onComplete: function(twn:FlxTween)
		{
			finished = true;
			finish();
		}
	});
}

function onFinish(e)
{
	e.cancel();

	if (newState != null)
		FlxG.switchState(newState);
	close();
}
