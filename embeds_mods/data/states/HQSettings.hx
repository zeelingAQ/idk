import ui.ButtonUI;
import ui.SettingOptionUI;
import flixel.addons.display.FlxBackdrop;
import flixel.input.keyboard.FlxKey;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.text.FlxTextAlign;
import flixel.text.FlxTextBorderStyle;
import funkin.options.PlayerSettings;
import funkin.backend.system.Controls;
import funkin.savedata.FunkinSave;
import openfl.display.BlendMode;
import openfl.display.BitmapData;
import util.GenUtil;
import ui.MessageWindowUI;
import util.PopUpUtil;
import Sys;
import funkin.backend.utils.DiscordUtil;

public static var sm_curSel:Int = 0;
var inSubMenu:Bool = false;
var sm_curCat:Int = 0;
var sm_subSel:Int = 0;
var scrollOffset:Int = 0;
var metronomeSnd:FlxSound;
var offsettingOption:Bool = false;
var changingKeyBind:Bool = false;
var targetControlOption:SettingOptionUI;
var mainOptions:Array<String> = ['Controls', 'Gameplay', 'Visuals', 'Language', 'Other'];
var mainOptionButtons:Array<ButtonUI> = [];
var targetSettingsArray:Array<Dynamic> = [];
var messageWindow:MessageWindowUI;
var controlSettings:Array<SettingOptionUI> = [];
var canControl:Bool = true;

var controlSettingsList = [
	{
		nameKey: 'LeftNote',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.A],
		parentValue: 'P1_NOTE_LEFT'
	},
	{
		nameKey: 'DownNote',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.S],
		parentValue: 'P1_NOTE_DOWN'
	},
	{
		nameKey: 'UpNote',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.W],
		parentValue: 'P1_NOTE_UP'
	},
	{
		nameKey: 'RightNote',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.D],
		parentValue: 'P1_NOTE_RIGHT'
	},
	{
		type: 'separator'
	},
	{
		nameKey: 'LeftUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.LEFT],
		parentValue: 'P1_LEFT'
	},
	{
		nameKey: 'DownUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.DOWN],
		parentValue: 'P1_DOWN'
	},
	{
		nameKey: 'UpUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.UP],
		parentValue: 'P1_UP'
	},
	{
		nameKey: 'RightUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.RIGHT],
		parentValue: 'P1_RIGHT'
	},
	{
		type: 'separator'
	},
	{
		nameKey: 'Dodge',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.SPACE],
		parentValue: 'P1_DODGE'
	},
	{
		type: 'separator'
	},
	{
		nameKey: 'AcceptUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.ENTER],
		parentValue: 'P1_ACCEPT'
	},
	{
		nameKey: 'BackUI',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.BACKSPACE],
		parentValue: 'P1_BACK'
	},
	{
		nameKey: 'Pause',
		descriptionKey: 'Placeholder Text',
		type: 'control',
		defaultValue: [FlxKey.ENTER],
		parentValue: 'P1_PAUSE'
	}
];

var gameplaySettings:Array<SettingOptionUI> = [];

var gameplaySettingsList = [
	{
		nameKey: 'Downscroll',
		descriptionKey: 'Notes come from the top instead of the bottom',
		type: 'bool',
		defaultValue: false,
		parentValue: 'downscroll'
	},
	{
		nameKey: 'Middlescroll',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'middleScroll'
	},
	{
		nameKey: 'StrumUnderlayAlpha',
		descriptionKey: 'Placeholder Text',
		type: 'int',
		defaultValue: false,
		parentValue: 'strumUnderlayAlpha',
		lowerLimit: 0,
		upperLimit: 100
	},
	{
		nameKey: 'PlayerStrumScale',
		descriptionKey: 'Placeholder Text',
		type: 'float',
		defaultValue: false,
		parentValue: 'playerStrumScale',
		lowerLimit: 1.0,
		upperLimit: 1.3
	},
	{
		nameKey: 'ScrollSpeed',
		descriptionKey: 'Placeholder Text',
		type: 'float',
		defaultValue: false,
		parentValue: 'playerStrumSpeed',
		lowerLimit: 1.0,
		upperLimit: 1.5
	},
	{
		nameKey: 'CamZoomOnBeat',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'camZoomOnBeat'
	},
	/*
		{
			nameKey: 'AutoPause',
			descriptionKey: 'Placeholder Text',
			type: 'bool',
			defaultValue: false,
			parentValue: 'autoPause'
		},
	 */
	{
		nameKey: 'SongOffset',
		descriptionKey: 'Placeholder Text',
		type: 'int',
		defaultValue: 0,
		parentValue: 'songOffset',
		lowerLimit: -999,
		upperLimit: 999
	},
	{
		nameKey: 'ResetButton',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'resetButtonEnabled'
	},
	{
		type: 'separator'
	},
	{
		nameKey: 'StreamedMusic',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'streamedMusic'
	},
	{
		nameKey: 'StreamedVocals',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'streamedVocals'
	}
];

var visualSettings:Array<SettingOptionUI> = [];

var visualSettingsList = [
	{
		nameKey: 'FlashingLights',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'flashingLights'
	},
	{
		nameKey: 'Shaders',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'gameplayShaders'
	},
	{
		nameKey: 'GPUCache',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'gpuOnlyBitmaps'
	},
	{
		nameKey: 'Anti-aliasing',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'antialiasing'
	},
	{
		nameKey: 'LowMemoryMode',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'lowMemoryMode'
	},
	{
		nameKey: 'SplashNotes',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'splashesEnabled'
	},
	{
		nameKey: 'Framerate',
		descriptionKey: 'Placeholder Text',
		type: 'int',
		defaultValue: 120,
		parentValue: 'framerate',
		lowerLimit: 60,
		upperLimit: 240
	}
];

var languageSettings:Array<SettingOptionUI> = [];

var languageSettingsList = [
	{
		nameKey: 'English',
		descriptionKey: 'Placeholder Text',
		type: 'language',
		defaultValue: 'en_US',
		parentValue: 'language',
	},
	{
		nameKey: 'Spanish',
		descriptionKey: 'Placeholder Text',
		type: 'language',
		defaultValue: 'es_US',
		parentValue: 'language'
	},
	{
		nameKey: 'Chinese',
		descriptionKey: 'Placeholder Text',
		type: 'language',
		defaultValue: 'zh-CN',
		parentValue: 'language'
	},
	{
		nameKey: 'Japanese',
		descriptionKey: 'Placeholder Text',
		type: 'language',
		defaultValue: 'ja',
		parentValue: 'language'
	}
];

var mobileSettings:Array<SettingOptionUI> = [];

var mobileSettingsList = [
	{
		nameKey: 'TouchPadAlpha',
		descriptionKey: 'Placeholder Text',
		type: 'float',
		defaultValue: false,
		parentValue: 'touchPadAlpha',
		lowerLimit: 0.1,
		upperLimit: 1
	},
	{
		nameKey: 'UiPadAlpha',
		descriptionKey: 'Placeholder Text',
		type: 'float',
		defaultValue: false,
		parentValue: 'uiPadAlpha',
		lowerLimit: 0.1,
		upperLimit: 1
	},
	{
		nameKey: 'PlayMode',
		descriptionKey: 'Placeholder Text',
		type: 'intchoice',
		defaultValue: 0,
		parentValue: 'playMode',
		choices: [0, 1],
		choiceNames: ['PlayModeHitbox', 'PlayModeLeft']
	},
	{
		nameKey: 'PadCustomize',
		descriptionKey: 'Placeholder Text',
		type: 'openCrossEditor',
		defaultValue: '',
		parentValue: ''
	},
	{
		nameKey: 'OldPadTexture',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: false,
		parentValue: 'oldPadTexture'
	},
	{
		nameKey: 'PreloadAssets',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'preloadAssets'
	},
];

var otherSettings:Array<SettingOptionUI> = [];

var otherSettingsList = [
	{
		nameKey: 'Mechanics',
		descriptionKey: 'Placeholder Text',
		type: 'bool',
		defaultValue: true,
		parentValue: 'mechanics'
	},
	{
		nameKey: 'DestroySaveData',
		descriptionKey: 'Placeholder Text',
		type: 'deleteData',
		defaultValue: '',
		parentValue: ''
	},
];

function create()
{
	DiscordUtil.changePresenceSince("In Settings", null);
	CoolUtil.playMusic(Paths.music("settings"));

	metronomeSnd = new FlxSound().loadEmbedded(Paths.sound('editors/charter/metronome'));

	bg_Spr = new FunkinSprite().loadGraphic(Paths.image('ui/common/background'));
	add(bg_Spr);

	bg_Spots = new FlxBackdrop(Paths.image('ui/common/spots'), FlxAxes.XY, 0, 0);
	bg_Spots.alpha = 1.0;
	add(bg_Spots);
	bg_Spots.velocity.set(15, 25);

	bg_Back = new FunkinSprite().loadGraphic(Paths.image('ui/common/back'));
	add(bg_Back);
	bg_Back.flipX = true;
	bg_Back.blend = BlendMode.MULTIPLY;

	// 「行动端选项」只在安卓/触屏构建里存在，电脑版不插这一项
	#if TOUCH_CONTROLS
	mainOptions.insert(4, 'Mobile Options');
	#end

	// 6 项时按 150 的间距会顶出屏幕，收紧到 132；5 项（电脑）保持原样
	var menuTop:Float = 170;
	var menuPitch:Float = (mainOptions.length > 5) ? 132 : 150;

	for (i in 0...mainOptions.length)
	{
		var menu_Button = new ButtonUI((50 + (40 * i)), menuTop + (menuPitch * i), 'basic');
		menu_Button.ID = i;
		menu_Button.text = i18n.tr('Settings/Catas/${mainOptions[i]}');

		// menu_Button.group.y += 95;

		add(menu_Button);
		mainOptionButtons.push(menu_Button);
	}

	// Generate Options
	for (i in 0...controlSettingsList.length)
	{
		var option = new SettingOptionUI(580, 180 + (i * 100), controlSettingsList[i]);
		option.ID = i;
		add(option);
		controlSettings.push(option);
	}

	for (i in 0...gameplaySettingsList.length)
	{
		var option = new SettingOptionUI(580, 180 + (i * 100), gameplaySettingsList[i]);
		option.ID = i;
		add(option);
		gameplaySettings.push(option);
	}

	for (i in 0...visualSettingsList.length)
	{
		var option = new SettingOptionUI(580, 180 + (i * 100), visualSettingsList[i]);
		option.ID = i;
		add(option);
		visualSettings.push(option);
	}

	// 语言项现在有四个，行距压到 85 才能全部落在窗口里
	for (i in 0...languageSettingsList.length)
	{
		var option = new SettingOptionUI(580, 160 + (i * 95), languageSettingsList[i]);
		option.ID = i;
		add(option);
		languageSettings.push(option);
	}

	// 行动端项现在有 6 个，行距压到 88 才不顶出屏幕
	for (i in 0...mobileSettingsList.length)
	{
		var option = new SettingOptionUI(580, 170 + (i * 88), mobileSettingsList[i]);
		option.ID = i;
		add(option);
		mobileSettings.push(option);
	}
	
	for (i in 0...otherSettingsList.length)
	{
		var option = new SettingOptionUI(580, 180 + (i * 100), otherSettingsList[i]);
		option.ID = i;
		add(option);
		otherSettings.push(option);
	}

	bg_TopBanner = new FlxBackdrop(Paths.image('ui/common/border'), FlxAxes.X, 0, 0);
	add(bg_TopBanner);
	bg_TopBanner.velocity.set(5, 0);

	bg_BtmBanner = new FlxBackdrop(Paths.image('ui/common/border'), FlxAxes.X, 0, 0);
	add(bg_BtmBanner);
	bg_BtmBanner.flipY = true;
	bg_BtmBanner.velocity.set(-5, 0);
	bg_BtmBanner.y = FlxG.height - bg_BtmBanner.height;

	dbgTxt = new flixel.text.FlxText(8, 58, 700, 'v11 set', 18);
	dbgTxt.setFormat(Paths.font('shingo.otf'), 18, 0xFFFF88, flixel.text.FlxTextAlign.LEFT, flixel.text.FlxText.FlxTextBorderStyle.OUTLINE, 0xFF000000);
	dbgTxt.borderSize = 1;
	dbgTxt.alpha = 0.9;
	add(dbgTxt);

	changeSelection(0);
	
	addTouchPad('LEFT_FULL', 'A_B');
	addTouchPadCamera();
}

var holdTime:Float = 0.0;
var lastBeatOffSet:Int = 0;
var lastSongBeatOffset:Int = 0;

function update(elapsed:Float)
{
	// 自救：只要没有子弹窗挂着，操作锁就必须放开。
	// 之前打开「按键自定义」后如果那个子状态没正常关掉，canControl 会永远停在 false，整页就点不动了。
	if (!canControl && subState == null && messageWindow == null)
		canControl = true;

	if (!changingKeyBind && messageWindow == null && canControl)
	{
		handleTaps();

		if (!inSubMenu)
		{
			if (controls.UP_P)
				changeSelection(-1);
			else if (controls.DOWN_P)
				changeSelection(1);

			if (FlxG.keys.justPressed.ENTER #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonA.justPressed #end)
				confirmSelection();
		}
		else
		{
			if (controls.UP_P)
				changeSelection(-1);
			else if (controls.DOWN_P)
				changeSelection(1);
			else if (controls.LEFT_P || controls.RIGHT_P)
			{
				for (option in targetSettingsArray)
				{
					if (!option.selected)
						continue;

					if (option.data.type == 'int')
						option.selection((controls.LEFT ? -1 : 1));
					else if (option.data.type == 'float')
						option.selection((controls.LEFT ? -0.1 : 0.1));
					else if (option.data.type == 'bool')
						option.selection(0);
					else if (option.data.type == 'choice' || option.data.type == 'intchoice')
						option.selection((controls.LEFT ? -1 : 1));
					break;
				}
			}

			if (controls.LEFT || controls.RIGHT)
			{
				holdTime += elapsed;

				if (holdTime >= 0.5)
				{
					for (option in targetSettingsArray)
					{
						if (option.selected && option.data.type == 'int')
							option.selection((controls.LEFT ? -1 : 1));
						if (option.selected && option.data.type == 'float')
							option.selection((controls.LEFT ? -0.1 : 0.1));
					}

					// 原来这里不重置 holdTime，超过 0.5 秒后每帧都会调一次 selection（数值瞬间冲到上限）
					// 改成按住后约 60ms 走一格
					holdTime = 0.44;
				}
			}
			else
			{
				holdTime = 0;
			}

			if (FlxG.keys.justPressed.ENTER #if TOUCH_CONTROLS || touchPad != null && touchPad.buttonA.justPressed #end)
				confirmSelection();
		}

		if (controls.BACK)
		{
			backSelection();
			FlxG.save.flush();
			Options.save();
		}
	}

	if (changingKeyBind && FlxG.keys.justPressed.ANY)
	{
		finishKeyChange(FlxG.keys.firstJustPressed());
	}

	if (offsettingOption)
	{
		FlxG.sound.music.volume = 0.5;
		if (lastBeatOffSet != Conductor.curBeat)
		{
			FlxG.camera.zoom += 0.03;
			lastBeatOffSet = Conductor.curBeat;
		}

		var beat = Math.floor(Conductor.getTimeInBeats(FlxG.sound.music.time));
		if (lastSongBeatOffset != beat)
		{
			metronomeSnd.play();
			lastSongBeatOffset = beat;
		}
	}
	else
	{
		FlxG.sound.music.volume = 1.0;
	}
	FlxG.camera.zoom = CoolUtil.fpsLerp(FlxG.camera.zoom, 1, 0.25);

	scrollOffset = sm_subSel - 3;

	for (spr in controlSettings)
	{
		spr.group.offset.x = CoolUtil.fpsLerp(spr.group.offset.x, 35 * FlxMath.bound(scrollOffset, 0, controlSettings.length - 7), 0.25);
		spr.group.offset.y = CoolUtil.fpsLerp(spr.group.offset.y, 100 * FlxMath.bound(scrollOffset, 0, controlSettings.length - 7), 0.25);
	}
	for (spr in gameplaySettings)
	{
		spr.group.offset.x = CoolUtil.fpsLerp(spr.group.offset.x, 35 * FlxMath.bound(scrollOffset, 0, gameplaySettings.length - 7), 0.25);
		spr.group.offset.y = CoolUtil.fpsLerp(spr.group.offset.y, 100 * FlxMath.bound(scrollOffset, 0, gameplaySettings.length - 7), 0.25);
	}
	for (spr in visualSettings)
	{
		// spr.group.offset.x = CoolUtil.fpsLerp(spr.group.offset.x, 35 * FlxMath.bound(scrollOffset, 0, visualSettings.length), 0.25);
		// spr.group.offset.y = CoolUtil.fpsLerp(spr.group.offset.y, 100 * FlxMath.bound(scrollOffset, 0, visualSettings.length), 0.25);
	}
}

function confirmSelection()
{
	if (!inSubMenu)
	{
		for (i in 0...mainOptionButtons.length)
		{
			if (mainOptionButtons[i].ID == sm_curSel)
				mainOptionButtons[i].selection(0);
		}

		if (!mainOptionButtons[sm_curSel].locked)
		{
			GenUtil.playUISound('confirm');

			sm_curCat = sm_curSel;

			inSubMenu = true;
			updateSubMenu();
		}
		else
		{
			GenUtil.playUISound('error');
		}
	}
	else
	{
		for (option in targetSettingsArray)
		{
			if (option.data.type == 'language' && !option.selected)
				option.option_Setting.text = '';
			if (option.selected && (option.data.type == 'bool' || option.data.type == 'language'))
			{
				option.selection(0);
				if (option.data.type == 'language')
				{
					i18n.loadFromString(Assets.getText('data/langs/${Options.language}/translations.json'));
					FlxG.resetState();
				}
			}
			if (option.selected && option.data.type == 'control')
			{
				new FlxTimer().start(0.0001, function(tmr:FlxTimer)
				{
					changingKeyBind = true;
					targetControlOption = option;
					promptKeyChange();
				});
			}
			if (option.selected && option.data.type == 'openCrossEditor')
			{
				canControl = false;
				try
				{
					mobile.funkin.backend.system.CrossPadEditor.onClose = function()
					{
						canControl = true;
					};
				}
				catch (e:Dynamic) {}
				openCrossPadEditor();
			}
			if (option.selected && (option.data.type == 'deleteData'))
			{
				canControl = false;
				if (!data.fromSong)
				{
					var messageData = {
						nameKey: 'DeleteData',
						mainTextKey: 'DeleteData',
						leftTextKey: 'No',
						rightTextKey: 'Yes',
						icon: 'danger',
						type: 'twochoice',
						leftAction: () -> {},
						rightAction: () ->
						{
							FlxG.save.data.tutorialCompleted = false;
							FlxG.save.data.kyubeyCoins = 0;
							FlxG.save.data.unlockedSongs = [];
							FlxG.save.data.unlockableSongs = [];

							FlxG.save.data.curStoryProgress = 0;
							FlxG.save.data.curStoryDiff = 'hard';

							FlxG.save.data.unlockedAchievements = [];
							FlxG.save.data.canUseGameJoltSync = true;

							FlxG.save.data.bestGauntletScoreStandard = 0;
							// FlxG.save.data.bestGauntletScoreEndless = 0;

							// GJ Stuff
							FlxG.save.data.curUserName = '';
							FlxG.save.data.curUserToken = '';

							// Achievement progress data
							FlxG.save.data.pinpointAccuracyProgress = 0;
							FlxG.save.data.devotedProgress = 0;

							// Startup
							FlxG.save.data.firstTimeSetupDone = false;
							FlxG.save.data.seeIntro = true;

							// Post Story mode content
							FlxG.save.data.freeplayUnlocked = false;
							FlxG.save.data.gauntletUnlocked = false;
							FlxG.save.data.accoladesUnlocked = false;
							FlxG.save.data.galleryUnlocked = false;
							FlxG.save.data.viewedMenu = [1, 2, 3, 4];

							if (signedIntoGJ)
							{
								PopUpUtil.gjPopup(i18n.tr('GameJolt/SignedOutForced'));
								signedIntoGJ = false;
							}

							// 清档：每一步单独兜住。关键点——FlxG.save.flush() 必须无条件执行。
							// 原来三步写在同一个 try 里，erase() 一旦抛错，后面的 flush 就被同一个 catch 跳过，
							// 上面的 firstTimeSetupDone/seeIntro 只改了内存、没有落盘；这时再手动关进程，
							// 重启后就跟没清过一样（初次设置不重来、开场语音照旧）。
							try { Options.__save.erase(); } catch (e:Any) trace('DestroySaveData options erase: $e');
							try { Options.__save.flush(); } catch (e:Any) trace('DestroySaveData options flush: $e');

							try
							{
								if (FunkinSave.save != null) FunkinSave.save.erase();
								if (FunkinSave.highscores != null) FunkinSave.highscores.clear();
								FunkinSave.flush();
							}
							catch (e:Any) trace('DestroySaveData funkinsave: $e');

							try { FlxG.save.flush(); } catch (e:Any) trace('DestroySaveData flixel save flush: $e');

							// 先把确认窗拆掉：它本身挂着一块独立相机（着色器关着时也在），
							// 原来是在这些还没拆的时候直接 Sys.exit，桌面版会卡在退出清理上、窗口就是不关。
							if (messageWindow != null)
							{
								messageWindow.destroy();
								messageWindow = null;
							}

							#if desktop
							// 等一帧让拆窗生效再退，不在回调里当场退
							new FlxTimer().start(0.2, function(_) Sys.exit(0));
							#else
							// 安卓/网页上 Sys.exit 不保证生效，直接重启游戏回到初始状态
							FlxG.resetGame();
							#end
						},
						completedAction: () ->
						{
							GenUtil.playUISound('confirm');
							if (messageWindow != null)
							{
								messageWindow.destroy();
								messageWindow = null;
							}
							new FlxTimer().start(0.1, function(_) {
							    canControl = true;
							});
						},
						backAction: () ->
						{
							GenUtil.playUISound('back');
							messageWindow.destroy();
							messageWindow = null;
							new FlxTimer().start(0.1, function(_) {
							    canControl = true;
							});
						}
					}
					messageWindow = new MessageWindowUI(messageData);
					add(messageWindow);
				}
				else
				{
					GenUtil.playUISound('error');
				}
			}
		}
	}
}

function updateSubMenu()
{
	switch (sm_curCat)
	{
		case 0:
			targetSettingsArray = controlSettings;
		case 1:
			targetSettingsArray = gameplaySettings;
		case 2:
			targetSettingsArray = visualSettings;
		case 3:
	        targetSettingsArray = languageSettings;
		#if TOUCH_CONTROLS
		case 4:
			targetSettingsArray = mobileSettings;
		#end
		default:
			targetSettingsArray = otherSettings;
	}

	for (option in targetSettingsArray)
	{
		option.active = true;
	}
	for (button in mainOptionButtons)
	{
		button.group.color = FlxColor.GRAY;
	}

	changeSelection(0);
}

function changeSelection(change:Int)
{
	if (!inSubMenu)
	{
		if (change != 0)
			GenUtil.playUISound('move');

		sm_curSel = FlxMath.wrap(sm_curSel + change, 0, mainOptionButtons.length - 1);

		for (i in 0...mainOptionButtons.length)
		{
			if (mainOptionButtons[i].ID == sm_curSel)
				mainOptionButtons[i].selected = true;
			else
				mainOptionButtons[i].selected = false;
		}

		for (grp in controlSettings)
			grp.group.visible = (sm_curSel == 0 ? true : false);
		for (grp in gameplaySettings)
			grp.group.visible = (sm_curSel == 1 ? true : false);
		for (grp in visualSettings)
			grp.group.visible = (sm_curSel == 2 ? true : false);
		for (grp in languageSettings)
			grp.group.visible = (sm_curSel == 3 ? true : false);
		#if TOUCH_CONTROLS
		for (grp in mobileSettings)
			grp.group.visible = (sm_curSel == 4 ? true : false);
		#else
		// 电脑版没有「行动端选项」，这几组设置永不显示
		for (grp in mobileSettings)
			grp.group.visible = false;
		#end
		for (grp in otherSettings)
			grp.group.visible = (sm_curSel == (mainOptionButtons.length - 1));
	}
	else
	{
		if (change != 0)
			GenUtil.playUISound('move');

		sm_subSel = FlxMath.wrap(sm_subSel + change, 0, targetSettingsArray.length - 1);

		for (i in 0...targetSettingsArray.length)
		{
			if (targetSettingsArray[i].ID == sm_subSel && targetSettingsArray[i].data.type == 'separator')
				sm_subSel = FlxMath.wrap(sm_subSel + change, 0, targetSettingsArray.length - 1);
		}

		offsettingOption = false;
		for (i in 0...targetSettingsArray.length)
		{
			if (targetSettingsArray[i].ID == sm_subSel)
				targetSettingsArray[i].selected = true;
			else
				targetSettingsArray[i].selected = false;

			if (targetSettingsArray[i].ID == sm_subSel && targetSettingsArray[i].data.nameKey == 'SongOffset')
				offsettingOption = true;
		}
	}
}

function backSelection()
{
	GenUtil.playUISound('back');

	if (!inSubMenu)
	{
		canControl = false;
		FlxG.sound.music.stop();
		!data.fromSong ? FlxG.switchState(new ModState("HQMainMenu")) : FlxG.switchState(new PlayState());
	}
	else
	{
		inSubMenu = false;
		updateSubMenu();
		sm_subSel = 0;

		for (option in targetSettingsArray)
		{
			option.selected = false;
			option.active = false;
		}
	}

	offsettingOption = false;
}

var overlay:FlxSprite;
var overlayRebindText:FlxText;

function promptKeyChange()
{
	overlay = new FlxSprite(-FlxG.width * 1, -FlxG.height * 1).makeGraphic(1, 1, FlxColor.BLACK);
	overlay.scale.set(FlxG.width * 4, FlxG.height * 4);
	add(overlay);
	overlay.alpha = 0.5;

	overlayRebindText = new FlxText(0, 0, FlxG.width, i18n.tr('Settings/RebindPrompt') + ' ' + i18n.tr('Settings/${targetControlOption.data.nameKey}'));
	overlayRebindText.setFormat(Paths.font("shingo.otf"), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, 0xFF0D090D);
	overlayRebindText.borderSize = 2.0;
	add(overlayRebindText);
	overlayRebindText.screenCenter();
}

function finishKeyChange(newKey:FlxKey)
{
	overlay?.destroy();
	overlayRebindText?.destroy();
	remove(overlay, true);
	remove(overlayRebindText, true);
	Reflect.setField(Options, targetControlOption.data.parentValue, [newKey]);
	Options.applyKeybinds();
	targetControlOption.option_Setting.text = targetControlOption.formatCurOption();
	changingKeyBind = false;
}

/* ------------------------------------------------------------------
 * 直接点选项（手机屏键不可靠时也能操作）
 * 点任意一行 = 选中并直接执行该行动作，一次点击就管用
 * 数值类：点左半边减、右半边加
 * ------------------------------------------------------------------ */
var tapHas:Bool = false;
var tapX:Float = 0;
var tapY:Float = 0;
var dbgTxt:Dynamic;

function readTap():Void
{
	tapHas = false;

	// 触摸优先。个别机型 FlxG.touches 拿不到，外层兜住，绝不让它把整个 update 打断
	try
	{
		for (t in FlxG.touches.list)
		{
			if (t != null && t.justPressed)
			{
				tapHas = true;
				tapX = t.x;
				tapY = t.y;
				return;
			}
		}
	}
	catch (e:Dynamic) {}

	if (FlxG.mouse.justPressed)
	{
		tapHas = true;
		tapX = FlxG.mouse.x;
		tapY = FlxG.mouse.y;
	}
}

function inBox(px:Float, py:Float, x:Float, y:Float, w:Float, h:Float):Bool
{
	return px >= x && px <= x + w && py >= y && py <= y + h;
}

function runRow(option:Dynamic, minus:Bool):Void
{
	if (option == null)
		return;

	if (option.data.type == 'separator')
		return;

	// 先让这一行成为当前选中行
	sm_subSel = option.ID;
	changeSelection(0);

	if (option.data.type == 'float')
	{
		var cur:Float = Reflect.field(Options, option.data.parentValue);
		var lo:Float = option.data.lowerLimit;
		var hi:Float = option.data.upperLimit;
		var nv:Float = cur + (minus ? -0.1 : 0.1);
		if (nv > hi + 0.001) nv = lo;
		if (nv < lo - 0.001) nv = hi;
		nv = Math.round(nv * 10) / 10;
		Reflect.setField(Options, option.data.parentValue, nv);
		option.option_Setting.text = Std.string(nv);
		FlxG.save.flush();
		GenUtil.playUISound('move');
		return;
	}

	if (option.data.type == 'int' || option.data.type == 'intchoice' || option.data.type == 'choice')
	{
		option.selection(minus ? -1 : 1);
		if (option.data.parentValue == 'playMode')
			Options.save();
		return;
	}

	// bool / 语言 / 改键 / 自定义 / 清档：等于按一下确认
	confirmSelection();
}

function handleTaps():Void
{
	if (subState != null)
		return;

	readTap();
	if (!tapHas)
		return;

	if (dbgTxt != null)
		dbgTxt.text = 'tap ' + Std.int(tapX) + ',' + Std.int(tapY)
			+ ' cc' + (canControl ? 1 : 0) + ' sub' + (subState != null ? 1 : 0);

	if (!inSubMenu)
	{
		for (btn in mainOptionButtons)
		{
			var bx:Float = btn.group.x;
			var by:Float = btn.group.y;
			var bw:Float = 420;
			var bh:Float = 110;
			if (btn.button_Sprite != null)
			{
				bw = btn.button_Sprite.width;
				bh = btn.button_Sprite.height;
			}
			if (!inBox(tapX, tapY, bx, by, bw, bh))
				continue;

			sm_curSel = btn.ID;
			changeSelection(0);
			confirmSelection();
			return;
		}
		return;
	}

	for (option in targetSettingsArray)
	{
		var ox:Float = option.group.x;
		var oy:Float = option.group.y;
		var ow:Float = option.option_BG.width;
		var oh:Float = option.option_BG.height;
		if (!inBox(tapX, tapY, ox, oy, ow, oh))
			continue;

		runRow(option, tapX < ox + ow * 0.5);
		return;
	}
}
