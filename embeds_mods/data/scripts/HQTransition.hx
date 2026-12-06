public static var instant:Bool = false;

var warm = null;
var barBG = null;
var barFill = null;
var elapsedTotal:Float = 0;
var fadingOut:Bool = false;
var finished:Bool = false;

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

	// 进歌方向：黑场压住，等预热走完再淡出
	blackSpr.alpha = 0.0;
	FlxTween.tween(blackSpr, {alpha: 1.0}, 0.18, {ease: FlxEase.sineIn});
	kyubey_spr.x -= 60;
	kyubey_spr.alpha = 1.0;
	FlxTween.tween(kyubey_spr, {x: kyubey_spr.x + 60}, 0.5, {ease: FlxEase.sineOut});

	// 细进度条：压在丘比下面，不显示数字
	barBG = new FlxSprite(0, FlxG.height * 0.865).makeGraphic(Math.round(FlxG.width * 0.34), 10, 0xFF1C1620);
	barBG.alpha = 0.85;
	barBG.screenCenter(X);
	barBG.scrollFactor.set(0, 0);
	add(barBG);

	barFill = new FlxSprite(barBG.x + 2, barBG.y + 2).makeGraphic(1, 6, 0xFFE45C8C);
	barFill.scrollFactor.set(0, 0);
	barFill.scale.x = 0.001;
	add(barFill);

	warm = new AssetWarmup(AssetWarmup.forSong());

	if (instant || warm.total == 0)
		startFadeOut();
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

	if (barFill != null)
		barFill.scale.x = Math.max(0.001, warm.progress * (barBG.width - 4));

	if ((warm.done && elapsedTotal > 0.6) || elapsedTotal > 6.0)
		startFadeOut();
}

function startFadeOut()
{
	if (fadingOut || finished) return;
	fadingOut = true;

	if (barBG != null)
		FlxTween.tween(barBG, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});
	if (barFill != null)
		FlxTween.tween(barFill, {alpha: 0.0}, 0.2, {ease: FlxEase.sineIn});

	FlxTween.tween(blackSpr, {alpha: 0.0}, 0.25, {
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
