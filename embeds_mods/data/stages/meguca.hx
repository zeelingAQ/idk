import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.text.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import util.GenUtil;

FlxG.sound.load(Paths.sound("meguca_kyubeydies"));
FlxG.sound.load(Paths.sound("meguca_gfdies"));
// 过场气泡文字是谱面 "Stage Event / Update Text" 塞进来的（params[1] 上方、params[2] 下方），
// 不是烤在视频里的，所以可以按语言查词。
function megaText(key:String, fallback:String):String
{
	if (key == null || key == '')
		return key;
	var v:String = i18n.tr('Meguca/Posts/' + key);
	if (v == null || v == '' || v == 'Meguca/Posts/' + key)
		return fallback;
	return v;
}

function create()
{
	megucaBG_Color = new FunkinSprite(0, 0);
	megucaBG_Color.loadSprite(Paths.image("stages/meguca/charbgs"));
	megucaBG_Color.scale.set(1.5, 1.5);
	megucaBG_Color.scrollFactor.set(1.0, 1.0);
	insert(members.indexOf(bf), megucaBG_Color);

	megucaBG_Overlay = new FunkinSprite(0, 0);
	megucaBG_Overlay.loadSprite(Paths.image("stages/meguca/posts"));
	megucaBG_Overlay.scale.set(1.5, 1.5);
	megucaBG_Overlay.scrollFactor.set(1.0, 1.0);
	add(megucaBG_Overlay);

	// 原来是 12px 字体再整体放大 3 倍：字先是按 12px 画进一张小画布，再被拉大 3 倍，
	// 笔画和字距都会被放大成模糊又对不齐的样子。改成直接用 36px 画、盒子也乘 3，
	// 位置、行高、右边缘都和放大版完全一致，只是不再放大位图。
	topPostText = new FlxText(1120, 15, 2400, megaText('Suffering', 'being Meguca is suffering...'));
	topPostText.setFormat(Paths.font("arial.ttf"), 36, 0xFF202938, FlxTextAlign.LEFT);
	add(topPostText);

	// 原先是 x=-395 宽 600、右对齐、scale 3。中文行比 "Meguca" 长，
	// 一旦超过 600 就会被 FlxText 在盒子左边界裁掉（比如“纯度”只剩“度”）。
	// 加宽到 900 并把 x 左移，保持右边缘不动。
	bottomPostText = new FlxText(-1295, 538, 2700, 'Meguca');
	bottomPostText.setFormat(Paths.font("arial.ttf"), 36, 0xFF202938, FlxTextAlign.RIGHT);
	add(bottomPostText);

	bf.visible = false;
}

function postCreate()
{
	PauseSubState.script = 'data/states/HQPauseMeguca';

	topBar = new FunkinSprite(0, -540).makeGraphic(1, 1, FlxColor.BLACK);
	topBar.scale.set(FlxG.width * 2, FlxG.height * 1);
	add(topBar);
	topBar.zoomFactor = 0.0;
	topBar.cameras = [camUI];

	btmBar = new FunkinSprite(0, FlxG.width * 1.5).makeGraphic(1, 1, FlxColor.BLACK);
	btmBar.scale.set(FlxG.width * 2, FlxG.height * 1);
	add(btmBar);
	btmBar.zoomFactor = 0.0;
	btmBar.cameras = [camUI];

	if (Options.gameplayShaders)
	{
		ntscShader = new CustomShader("ntsc_1");
		FlxG.camera.addShader(ntscShader);
	}

	preloadedVid = GenUtil.createVideo("meguca", 0.1, true, 0, 0);
	add(preloadedVid);
	preloadedVid.play();
	preloadedVid.pause();
	preloadedVid.visible = false;
}

var totalElapsed:Float = 0.0;

function update(elapsed:Float)
{
	totalElapsed += elapsed;

	// 原来每次命中都会 new FlxTimer + 立刻重排一整段 3 倍缩放的长文本，按键多时就是一顿一顿的
	if (postTextDirty)
	{
		postTextCooldown -= elapsed;
		if (postTextCooldown <= 0.0)
		{
			postTextDirty = false;
			postTextCooldown = 0.05;
			refreshPostText();
		}
	}
}

function onEvent(e)
{
	var params:Array = e.event.params;
	if (e.event.name == "Stage Event")
	{
		switch (params[0])
		{
			case "Swap Char":
				bf.visible = true;
				strumLines.members[2].characters[0].visible = false;

			case "Update Text":
				topPostText.text = megaText(params[1], params[1]);
				bottomPostText.text = megaText(params[2], params[2]);

			case "Play Sound":
				FlxG.sound.play(Paths.sound("meguca_kyubeydies"));

			case "Random Border":
				topBar.y = FlxG.random.int(-300, -200);
				btmBar.y = FlxG.random.int(1350, 1450);

			case "Remove Border":
				topBar.visible = false;
				btmBar.visible = false;
		}
	}
}

function onPlayerHit(e)
{
	e.cancel();

	if (e == null)
		return;

	updateGFText();
}

function onPlayerMiss(e)
{
	e.cancel();

	if (e == null)
		return;

	updateGFText();
}

function soulGemUpdate()
{
	updateGFText();
}

function updateGFText()
{
	// TODO: make this a general function to calc fc rank
	var fcRank:String = 'N/A';
	if (totalAccuracyAmount == 0)
		fcRank = 'N/A';
	else
	{
		if (hits.get('sick') >= 1 && hits.get('good') == 0 && hits.get('bad') == 0 && hits.get('shit') == 0 && misses == 0)
			fcRank = 'MFC';
		else if (hits.get('good') >= 1 && hits.get('bad') == 0 && hits.get('shit') == 0 && misses == 0)
			fcRank = 'GFC';
		else if (hits.get('bad') >= 1 && hits.get('shit') == 0 && misses == 0)
			fcRank = 'FC';
		else if (hits.get('shit') >= 1 && misses == 0)
			fcRank = 'FC';
		else if (misses >= 1 && misses <= 9)
			fcRank = 'SDCB';
		else if (misses >= 10)
			fcRank = 'Clear';
	}

	pendingFCRank = fcRank;
	postTextDirty = true;
	postTextCooldown = 0.0;
}

var pendingFCRank:String = 'N/A';
var postTextDirty:Bool = false;
var postTextCooldown:Float = 0.0;
var postTextLast:String = '';

function refreshPostText()
{
	if (bottomPostText == null || pendingFCRank == null)
		return;

	var str:String = i18n.tr("HUD/MegucaToo") + '\n'
		+ i18n.tr("HUD/Purity") + ': ${FlxMath.roundDecimal(purity * 100, 0)}%\n'
		+ i18n.tr("HUD/Score") + ': ${songScore}\n'
		+ i18n.tr("HUD/TargetScore") + ': ${targetScore}\n'
		+ i18n.tr("HUD/Multiplier") + ': ${GenUtil.padMultiplier(comboMulti)}\n'
		+ i18n.tr("HUD/Breaks") + ': ${misses}\n'
		+ i18n.tr("HUD/Accuracy") + ': ${FlxMath.roundDecimal(accuracy * 100, 2)}% [${curRating.rating}]\n'
		+ i18n.tr("HUD/FCRank") + ': ${pendingFCRank}';

	if (str != postTextLast)
	{
		postTextLast = str;
		bottomPostText.text = str;
	}

	if (bottomPostText.y != 636)
		bottomPostText.y = 636;
}

function onGamePause(e)
{
}

function onSubstateClose(e)
{
	if (paused)
	{
	}
}
