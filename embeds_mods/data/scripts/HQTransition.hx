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
var botBorder = null;
var barBG = null;
var barFill = null;
var barTip = null;
var shimmer = null;
var glow = null;
var barW:Float = 0;
var barH:Float = 8;

function postCreate(e)
{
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

	if (instant || warm.total == 0)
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
	FlxTween.tween(bg.scale, {x: bg.scale.x * 1.05, y: bg.scale.y * 1.05}, 8, {ease: FlxEase.sineInOut, type: FlxTweenType.PINGPONG});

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

	// 底部花边：用 ui/common/border 横铺，缓慢往右滚
	botBorder = new FlxBackdrop(Paths.image('ui/common/border'), X);
	botBorder.setGraphicSize(Math.round(sw), Math.round(sh * 0.045));
	botBorder.updateHitbox();
	botBorder.setPosition(0, sh - botBorder.height);
	botBorder.scrollFactor.set(0, 0);
	botBorder.velocity.x = 90;
	botBorder.alpha = 0.75;
	add(botBorder);

	// 丘比挪到右侧偏上，给进度条腾位置，并加一层粉色残影
	kyubey_spr.setPosition(sw * 0.74, sh * 0.46);
	kyubey_spr.animation.frameRate = 20;

	glow = new FlxSprite();
	glow.frames = kyubey_spr.frames;
	glow.frame = kyubey_spr.frame;
	glow.setPosition(kyubey_spr.x + 10, kyubey_spr.y + 6);
	glow.scrollFactor.set(0, 0);
	glow.color = 0xFFE45C8C;
	glow.alpha = 0.28;
	glow.scale.set(kyubey_spr.scale.x * 1.12, kyubey_spr.scale.y * 1.12);
	add(glow);
	glow.animation.play('run');

	// 进度条：深底 + 粉填充 + 右端亮点 + 一道扫光
	barW = sw * 0.6;
	barBG = new FlxSprite(0, 0).makeGraphic(Math.round(barW), Math.round(barH), 0xFF141018);
	barBG.screenCenter(X);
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
	botBorder.alpha = 0;
	kyubey_spr.alpha = 0;
	glow.alpha = 0;
	barBG.alpha = 0;
	barFill.alpha = 0;
	barTip.alpha = 0;
	shimmer.alpha = 0;
	FlxTween.tween(bg, {alpha: 0.55}, 0.45, {ease: FlxEase.sineOut});
	FlxTween.tween(bgDim, {alpha: 0.55}, 0.45, {ease: FlxEase.sineOut});
	FlxTween.tween(botBorder, {alpha: 0.75}, 0.5, {ease: FlxEase.sineOut});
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
	while (!warm.done && guard < 2)
	{
		warm.step();
		guard++;
	}

	var p:Float = warm.progress;
	if (p < 0.001) p = 0.001;

	if (uiBuilt)
	{
		barFill.scale.x = p;
		barTip.x = barBG.x + barW * p - 2;
		barTip.alpha = 0.55 + 0.45 * Math.abs(Math.sin(elapsedTotal * 6));

		var filled:Float = barW * p;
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
			glow.setPosition(kyubey_spr.x + 12, kyubey_spr.y + 7);
			glow.alpha = 0.2 + p * 0.25;
		}
	}

	if ((warm.done && elapsedTotal > 0.7) || elapsedTotal > 6.0)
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
		FlxTween.tween(botBorder, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
		FlxTween.tween(glow, {alpha: 0.0}, 0.22, {ease: FlxEase.sineIn});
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
