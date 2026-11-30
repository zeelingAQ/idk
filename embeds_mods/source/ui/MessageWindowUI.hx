import flixel.text.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import flixel.text.FlxText.FlxTextBorderStyle;
import funkin.backend.system.Control;
import BlurFilter;
import ui.ButtonUI;
import mobile.objects.TouchPad;
import flixel.util.FlxDestroyUtil;

class MessageWindowUI extends FlxBasic
{
	public var group:FlxSpriteGroup;

	var iconTimer:FlxTimer;

	var blur:BlurFilter;

	var scrollTween:FlxTween;
	
	var touchPad:TouchPad;

	public function new(theData:Dynamic)
	{
		super();

		data = theData;

		group = new FlxSpriteGroup();

		messageCam = new FlxCamera();
		messageCam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(messageCam, false);
		messageCam.scroll.y -= 15;
		scrollTween = FlxTween.num(-15, 0, 0.5, {ease: FlxEase.expoOut}, function(num:Float)
		{
			messageCam.scroll.y = num;
		});

		if (Options.gameplayShaders)
		{
			blur = new BlurFilter(0.0);
			blur.apply(FlxG.camera);
			FlxTween.num(0.0, 15, 0.50, {ease: FlxEase.expoOut}, function(num:Float)
			{
				blur.set(num);
			});
		}

		msgBG = new FunkinSprite(0, 0).makeGraphic(1920, 1080, FlxColor.BLACK);
		msgBG.scale.set(FlxG.width * 2, FlxG.height * 2);
		add(msgBG);
		msgBG.alpha = 0.0;
		FlxTween.tween(msgBG, {alpha: 0.75}, 0.50, {ease: FlxEase.expoOut});
		msgBG.cameras = [messageCam];

		msgBox = new FunkinSprite().loadGraphic(Paths.image('ui/common/window'));
		add(msgBox).cameras = [messageCam];
		msgBox.screenCenter();

		msgHeader = new FlxText(msgBox.x, msgBox.y + 52, msgBox.width, i18n.tr('Message/Header/${data.nameKey}'));
		msgHeader.setFormat(Paths.font("shingo.otf"), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF0D090D);
		msgHeader.borderSize = 2.5;
		add(msgHeader).cameras = [messageCam];
		msgHeader.cameras = [messageCam];

		var textToUse = data.nameKey;
		if (data.mainTextKey != null)
			textToUse = data.mainTextKey;

		msgMain = new FlxText(msgBox.x + 75, msgBox.y + 250, msgBox.width - 150, i18n.tr('Message/${data.mainTextKey}'));
		msgMain.setFormat(Paths.font("shingo.otf"), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF0D090D);
		msgMain.borderSize = 2.5;
		add(msgMain).cameras = [messageCam];

		var iconToUse = 'info';
		if (data.icon != null)
			iconToUse = data.icon;
		msgIcon = new FunkinSprite(msgBox.x + 50, msgBox.y + 17).loadGraphic(Paths.image('ui/common/window_icon_${iconToUse}'));
		add(msgIcon).cameras = [messageCam];
		msgIcon.alpha = 0.0;
		msgIcon.y -= 25;
		FlxTween.tween(msgIcon, {y: msgIcon.y + 25, alpha: 1.0}, 0.50, {
			ease: FlxEase.elasticInOut,
			onComplete: function(twn:FlxTween)
			{
				add(GenUtil.glowPulse(msgIcon, 1.0, 0.5, 1.0)).cameras = [messageCam];
			}
		});

		if (iconToUse == 'danger')
		{
			iconTimer = new FlxTimer().start(2.5, function(tmr:FlxTimer)
			{
				add(GenUtil.glowPulse(msgIcon, 1.0, 0.5, 1.0)).cameras = [messageCam];
			}, 0);
		}

		switch (data.type)
		{
			case 'twochoice':
				lButton = new ButtonUI(0, 650, 'basic');
				lButton.text = i18n.tr('Message/Options/${data.leftTextKey}');
				add(lButton.group).cameras = [messageCam];
				lButton.group.screenCenter(FlxAxes.X);
				lButton.group.x -= 250;

				rButton = new ButtonUI(0, 650, 'basic');
				rButton.text = i18n.tr('Message/Options/${data.rightTextKey}');
				add(rButton.group).cameras = [messageCam];
				rButton.group.screenCenter(FlxAxes.X);
				rButton.group.x += 250;

			case 'languagechoose':
				englishOp = new FunkinSprite(msgBox.x, msgBox.y + 400).loadGraphic(Paths.image('ui/settings/english'));
				add(englishOp).cameras = [messageCam];
				englishOp.x = (msgBox.x + msgBox.width / 2 - englishOp.width / 2) - 400;
				englishOp.scale.set(1.5, 1.5);

				spanishOp = new FunkinSprite(msgBox.x, msgBox.y + 400).loadGraphic(Paths.image('ui/settings/spanish'));
				add(spanishOp).cameras = [messageCam];
				spanishOp.x = (msgBox.x + msgBox.width / 2 - spanishOp.width / 2);
				spanishOp.scale.set(1.5, 1.5);

				chineseOp = new FunkinSprite(msgBox.x, msgBox.y + 400).loadGraphic(Paths.image('ui/settings/chinese'));
				add(chineseOp).cameras = [messageCam];
				chineseOp.x = (msgBox.x + msgBox.width / 2 - chineseOp.width / 2) + 400;
				chineseOp.scale.set(1.5, 1.5);
		}

		GenUtil.playUISound('open');
		
		addTouchPad('LEFT_RIGHT', 'A_B');
	    touchPad.cameras = [messageCam];
	}

	public override function update(elapsed)
	{
		super.update(elapsed);
	}

	public function add(obj)
	{
		group.add(obj);
	}

	public function remove(obj)
	{
		group.remove(obj);
	}

	override function update(elapsed)
	{
		super.update(elapsed);
		group.update();

		// languagechoose 类型没有左右按钮，直接按键盘/触屏 A 会空引用崩溃，这里分开处理
		if (data.type == 'languagechoose')
		{
			// 手机上触摸会被 FlxG.mouse 接住；press 也算，避免 justPressed 那一帧被吞掉
			if (FlxG.mouse.justPressed || FlxG.mouse.pressed)
			{
				if (tapOverlaps(englishOp))
					chooseLanguage('en_US');
				else if (tapOverlaps(spanishOp))
					chooseLanguage('es_US');
				else if (tapOverlaps(chineseOp))
					chooseLanguage('zh-CN');
			}
			return;
		}

		if ((FlxG.keys.justPressed.LEFT || FlxG.keys.justPressed.A #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonLeft.justPressed #end) && !lButton.selected)
		{
			GenUtil.playUISound('move');
			lButton.selected = true;
			rButton.selected = false;
		}
		else if ((FlxG.keys.justPressed.RIGHT || FlxG.keys.justPressed.D #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonRight.justPressed #end) && !rButton.selected)
		{
			GenUtil.playUISound('move');
			lButton.selected = false;
			rButton.selected = true;
		}
		else if (FlxG.keys.justPressed.ENTER #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonA.justPressed #end)
		{
			new FlxTimer().start(0.0001, function(tmr:FlxTimer)
			{
				if (lButton.selected)
				{
					data.leftAction();
					data.completedAction();
					GenUtil.playUISound('close');
				}
				else if (rButton.selected)
				{
					data.rightAction();
					data.completedAction();
					GenUtil.playUISound('close');
				}
			});
		}
		else if ((FlxG.keys.justPressed.ESCAPE #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonB.justPressed #end))
		{
			new FlxTimer().start(0.0001, function(tmr:FlxTimer)
			{
				if (data.backAction != null)
					data.backAction();
				GenUtil.playUISound('close');
			});
		}
	}

	// 旗子图标 scale 是 1.5，引擎自带的 mouseOverlaps 不乘缩放，这里自己算
	function tapOverlaps(spr:FunkinSprite):Bool
	{
		if (spr == null || !spr.visible)
			return false;

		var pos:Dynamic = FlxG.mouse.getWorldPosition(messageCam);
		if (pos == null)
			return false;

		var w:Float = spr.width * spr.scale.x;
		var h:Float = spr.height * spr.scale.y;
		var left:Float = spr.x + (spr.offset.x * spr.scale.x);
		var top:Float = spr.y + (spr.offset.y * spr.scale.y);

		return pos.x >= left && pos.x <= left + w && pos.y >= top && pos.y <= top + h;
	}

	var qtChosen:Bool = false;

	function chooseLanguage(code:String)
	{
		if (qtChosen)
			return;
		qtChosen = true;

		Options.language = code;
		try
		{
			FlxG.save.data.qtLang = code;
			FlxG.save.data.language = code;
			FlxG.save.flush();
		}
		catch (e:Any) {}

		try
		{
			i18n.loadFromString(Assets.getText('data/langs/${code}/translations.json'));
		}
		catch (e:Any) {}

		GenUtil.playUISound('confirm');
		data.completedAction();
	}

	override function draw()
	{
		super.draw();
		group.draw();
	}

	override function destroy()
	{
		group.destroy();

		scrollTween.cancel();
		if (Options.gameplayShaders)
			blur.remove(FlxG.camera);
		FlxG.cameras.remove(messageCam);
		FlxTween.cancelTweensOf(msgIcon);
		iconTimer?.cancel();

		super.destroy();
	}
	
	function addTouchPad(DPad:String, Action:String)
	{
		#if TOUCH_CONTROLS
		touchPad = new TouchPad(DPad, Action);
		add(touchPad);
		#end
	}
}
