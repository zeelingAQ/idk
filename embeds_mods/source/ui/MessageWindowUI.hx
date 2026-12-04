import flixel.text.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import flixel.text.FlxText.FlxTextBorderStyle;
import funkin.backend.system.Control;
import BlurFilter;
import ui.ButtonUI;
#if TOUCH_CONTROLS
import mobile.objects.TouchPad;
#end
import flixel.util.FlxDestroyUtil;

class MessageWindowUI extends FlxBasic
{
	public var group:FlxSpriteGroup;

	var iconTimer:FlxTimer;

	var blur:BlurFilter;
	// 每次开窗都 new BlurFilter 会重新编译一整套模糊着色器；改成全局复用一份
	static var sharedBlur:BlurFilter;

	var scrollTween:FlxTween;
	
	#if TOUCH_CONTROLS
	var touchPad:TouchPad;
	#end

	// 语言选择窗的四面旗（原来这三个变量没声明，靠发动机别处的字段才没报错，这里补上）
	public var englishOp:FunkinSprite;
	public var spanishOp:FunkinSprite;
	public var chineseOp:FunkinSprite;
	public var japaneseOp:FunkinSprite;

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
			if (sharedBlur == null)
				sharedBlur = new BlurFilter(0.0);
			blur = sharedBlur;
			blur.set(0.0);
			// 同一个滤镜实例可能还挂在主相机上（上一个窗口没走到 destroy），先摘干净再加，
			// 否则 filters 里会重复同一个滤镜，每帧跑多次全屏模糊
			if (FlxG.camera.filters != null)
				while (FlxG.camera.filters.indexOf(blur) != -1)
					FlxG.camera.filters.remove(blur);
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

		// 语言选择窗用加宽底图（2118×706，花纹按 30px 周期无缝拼接），其余弹窗仍用原 1278×706
		var langWide:Bool = (data.type == 'languagechoose');
		msgBox = new FunkinSprite().loadGraphic(Paths.image(langWide ? 'ui/common/window_wide' : 'ui/common/window'));
		add(msgBox).cameras = [messageCam];

		var boxScale:Float = 1.0;
		if (langWide)
		{
			// 屏幕比底图窄时整体等比缩，绝不让窗口超出画面
			boxScale = Math.min(1.0, (FlxG.width - 40) / msgBox.width);
			msgBox.scale.set(boxScale, boxScale);
			msgBox.x = (FlxG.width - msgBox.width * boxScale) / 2;
			msgBox.y = (FlxG.height - msgBox.height * boxScale) / 2;
		}
		else
			msgBox.screenCenter();

		msgHeader = new FlxText(msgBox.x, msgBox.y + 52, msgBox.width, i18n.tr('Message/Header/${data.nameKey}'));
		msgHeader.setFormat(Paths.font("shingo.otf"), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF0D090D);
		msgHeader.borderSize = 2.5;
		if (langWide)
		{
			msgHeader.width = msgBox.width * boxScale;
			msgHeader.y = msgBox.y + 52 * boxScale;
		}
		add(msgHeader).cameras = [messageCam];
		msgHeader.cameras = [messageCam];

		var textToUse = data.nameKey;
		if (data.mainTextKey != null)
			textToUse = data.mainTextKey;

		msgMain = new FlxText(msgBox.x + 75, msgBox.y + 250, msgBox.width - 150, i18n.tr('Message/${data.mainTextKey}'));
		msgMain.setFormat(Paths.font("shingo.otf"), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF0D090D);
		msgMain.borderSize = 2.5;
		if (langWide)
		{
			msgMain.width = msgBox.width * boxScale - 150;
			msgMain.y = msgBox.y + 250 * boxScale;
		}
		add(msgMain).cameras = [messageCam];

		var iconToUse = 'info';
		if (data.icon != null)
			iconToUse = data.icon;
		msgIcon = new FunkinSprite(msgBox.x + 50, msgBox.y + 17).loadGraphic(Paths.image('ui/common/window_icon_${iconToUse}'));
		if (langWide)
		{
			msgIcon.scale.set(boxScale, boxScale);
			msgIcon.x = msgBox.x + 50 * boxScale;
			msgIcon.y = msgBox.y + 17 * boxScale;
		}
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

				// 原来两个按钮默认都没选中，ENTER 会同时不满足两个分支，等于按了没反应
				// 默认把高亮放在右按钮（是/确定），ENTER 直接执行 rightAction
				lButton.selected = false;
				rButton.selected = true;

			case 'languagechoose':
				// 四面旗一排：英语 / 西语 / 日语 / 中文，按加宽后的窗口宽度均分
				var flagNames:Array<String> = ['english', 'spanish', 'japanese', 'chinese'];
				var flagCodes:Array<String> = ['en_US', 'es_US', 'ja', 'zh-CN'];
				var flags:Array<FunkinSprite> = [];
				var boxW:Float = msgBox.width * boxScale;
				// 间距按窗口宽度的 2.5% 固定取值，再按剩余宽度算缩放：
				// 4 面旗 + 中间 3 个间距，左右各留 1 个间距，整排严格居中、永不重叠。
				var gap:Float = boxW * 0.025;
				var fitScale:Float = (boxW - gap * 5) / (300 * 4);
				var flagScale:Float = Math.min(fitScale, 1.5);
				var flagW:Float = 300 * flagScale;
				var rowW:Float = flagW * 4 + gap * 3;
				var startX:Float = msgBox.x + (boxW - rowW) / 2;
				var flagY:Float = msgBox.y + 380 * boxScale;
				for (i in 0...flagNames.length)
				{
					var flag = new FunkinSprite(startX, flagY).loadGraphic(Paths.image('ui/settings/${flagNames[i]}'));
					add(flag).cameras = [messageCam];
					flag.scale.set(flagScale, flagScale);
					flag.x = startX + i * (flagW + gap);
					flags.push(flag);
				}
				englishOp = flags[0];
				spanishOp = flags[1];
				japaneseOp = flags[2];
				chineseOp = flags[3];
				languageFlags = flags;
				languageFlagCodes = flagCodes;
		}

		GenUtil.playUISound('open');
		
		// 语言选择是纯点击操作（点旗子直接选），不需要方向键和 A/B 键；
		// 其它消息窗（twochoice 之类）仍然要按键，才加触摸板。
		if (data.type != 'languagechoose')
		{
			addTouchPad('LEFT_RIGHT', 'A_B');
			#if TOUCH_CONTROLS
			if (touchPad != null) touchPad.cameras = [messageCam];
			#end
		}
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
			if ((FlxG.mouse.justPressed || FlxG.mouse.pressed) && languageFlags != null)
			{
				for (i in 0...languageFlags.length)
				{
					if (tapOverlaps(languageFlags[i]))
					{
						chooseLanguage(languageFlagCodes[i]);
						break;
					}
				}
			}
			return;
		}

		// [PC] 桌面版鼠标点击左右按钮：原来只能用键盘 ENTER，点"确定"没反应
		#if desktop
		if (FlxG.mouse.justPressed && (lButton != null || rButton != null))
		{
			var mp:Dynamic = FlxG.mouse.getWorldPosition(messageCam);
			if (mp != null)
			{
				var hitR:Bool = (rButton != null) && groupHit(rButton.group, mp);
				var hitL:Bool = (lButton != null) && groupHit(lButton.group, mp);
				if (hitR || hitL)
				{
					new FlxTimer().start(0.0001, function(tmr:FlxTimer)
					{
						if (hitR && data != null && data.rightAction != null) data.rightAction();
						else if (hitL && data != null && data.leftAction != null) data.leftAction();
						if (data != null && data.completedAction != null) data.completedAction();
						GenUtil.playUISound('close');
					});
					return;
				}
			}
		}
		#end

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
				else
				{
					// 只有左边高亮才走"否"，其余情况（含两边都没高亮）一律走"是/确定"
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

	// [PC] 按钮组命中：ButtonUI 的 group 里每个成员各算一次屏幕包围盒
	function groupHit(g:FlxSpriteGroup, pos:Dynamic):Bool
	{
		if (g == null || pos == null)
			return false;
		for (m in g.members)
		{
			var spr:FlxSprite = cast m;
			if (spr == null || !spr.visible)
				continue;
			var b = spr.getScreenBounds();
			if (b != null && pos.x >= b.x && pos.x <= b.x + b.width && pos.y >= b.y && pos.y <= b.y + b.height)
				return true;
		}
		return false;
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

	var languageFlags:Array<FunkinSprite>;
	var languageFlagCodes:Array<String>;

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
		// 不管着色器开关当前是什么，都摘掉，避免关掉着色器后滤镜还留在主相机上每帧空跑
		if (blur != null && FlxG.camera.filters != null)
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
