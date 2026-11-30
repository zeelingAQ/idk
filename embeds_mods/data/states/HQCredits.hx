import ui.CreditInfoUI;
import flixel.addons.display.FlxBackdrop;
import funkin.menus.FreeplayState.FreeplaySonglist;
import funkin.savedata.FunkinSave;
import funkin.backend.utils.DiscordUtil;

public static var cm_curSel:Int = 0;
var canControl:Bool = true;
var portrait:FunkinSprite;
var songInfos:Array<CreditInfoUI> = [];
var scroll_OffsetX:Float = 0;
var scroll_OffsetY:Float = 0;
var songInfos_OriginalX:Array<Float> = [];
var songInfos_OriginalY:Array<Float> = [];
var scroll_Tweens:Array<FlxTween> = [];
var confirmingSong:Bool = false;

var credits = [
	{
		imgName: 'kixel',
		name: 'Kixel',
		role: 'Lead Director, Lead Art & Animation Director,\nConcept Artist, Story Writer',
		roleCN: '总导演，美术与动画总监，\n概念美术，剧本',
		tworow: true
	},
	{
		imgName: 'sector',
		name: 'Sector',
		role: 'Director, Lead Program Director, Artist, Cleanup Artist,\nAnimator',
		roleCN: '导演，程序总监，美术，\n清理美术，动画',
		tworow: true
	},
	{
		imgName: 'spore',
		name: 'Sp0re',
		role: 'Co-Director, Lead Music Director,\nLead Story Writer, Chromatic Maker',
		roleCN: '副导演，音乐总监，\n主编剧，色彩设计',
		tworow: true
	},
	{
		imgName: 'chumbot',
		name: 'chum-bot',
		role: 'Co-Director, Musician, Story Writer',
		roleCN: '副导演，音乐，编剧',
		tworow: false
	},
	{
		imgName: 'pablito',
		name: 'GamerPablito',
		role: 'Programmer, Translator (ES)',
		roleCN: '程序，西班牙语翻译',
		tworow: false
	},
	{
		imgName: 'revdev',
		name: 'RevDev',
		role: 'Lead Witch Aesthetic Artist, BG Artist',
		roleCN: '魔女风格主美术，背景美术',
		tworow: false
	},
	{
		imgName: 'torr',
		name: 'Torresmmo',
		role: 'Artist and Animator',
		roleCN: '美术，动画',
		tworow: false
	},
	{
		imgName: 'teri',
		name: 'Teri',
		role: 'Artist and BG Artist',
		roleCN: '美术，背景美术',
		tworow: false
	},
	{
		imgName: 'moth',
		name: 'endtimeillusionist',
		role: 'Artist',
		roleCN: '美术',
		tworow: false
	},
	{
		imgName: 'faro',
		name: 'Far0',
		role: 'Artist',
		roleCN: '美术',
		tworow: false
	},
	{
		imgName: 'retrodetro',
		name: 'RetroDetro',
		role: 'BG Artist, Animatic Animator, Animator',
		roleCN: '背景美术，分镜动画，动画',
		tworow: false
	},
	{
		imgName: 'cuffee',
		name: 'cuffeekawaii',
		role: 'Artist',
		roleCN: '美术',
		tworow: false
	},
	{
		imgName: 'akoy',
		name: 'akoy!',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'mag',
		name: 'Mag',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'sinn',
		name: 'Sinn',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'oreo',
		name: 'Sleepy_Oreo',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'jordo',
		name: 'JordoPrice',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'clover',
		name: 'cloverderus',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'penkaru',
		name: 'Penkaru',
		role: 'Musician',
		roleCN: '音乐',
		tworow: false
	},
	{
		imgName: 'fade',
		name: 'Fade_R',
		role: 'Charter',
		roleCN: '谱面',
		tworow: false
	},
	{
		imgName: 'flootena',
		name: 'Flootena',
		role: 'Charter',
		roleCN: '谱面',
		tworow: false
	},
	{
		imgName: 'maskly',
		name: 'BlackMaskly',
		role: 'Charter',
		roleCN: '谱面',
		tworow: false
	},
	{
		imgName: 'tau',
		name: 'TAU',
		role: 'Editor',
		roleCN: '剪辑',
		tworow: false
	},
	{
		imgName: 'blitz',
		name: 'Blitz',
		role: 'Voice Actress',
		roleCN: '配音',
		tworow: false
	},
	{
		imgName: 'cyancat',
		name: 'Cyancat',
		role: 'Translator (JP)',
		roleCN: '日语翻译',
		tworow: false
	}
];

function create()
{
	DiscordUtil.changePresenceSince("In Credits", null);
	// PRELOAD
	for (i in 0...credits.length)
	{
		graphicCache.cache(Paths.image('ui/credits/portraits/' + credits[i].imgName));
	}

	bg_Spr = new FunkinSprite().loadGraphic(Paths.image('ui/common/background'));
	add(bg_Spr);
	bg_Spr.color = FlxColor.GRAY;

	bg_Spots = new FlxBackdrop(Paths.image('ui/common/spots'), FlxAxes.XY, 0, 0);
	bg_Spots.alpha = 1.0;
	add(bg_Spots);
	bg_Spots.color = FlxColor.GRAY;
	bg_Spots.velocity.set(15, 25);

	bg_Back = new FunkinSprite().loadGraphic(Paths.image('ui/common/back'));
	add(bg_Back);
	bg_Back.flipX = true;
	bg_Back.blend = BlendMode.MULTIPLY;

	for (i in 0...credits.length)
	{
		var songinfo = new CreditInfoUI((100 + (25 * i)), (465 + (180 * i)), credits[i]);
		songinfo.ID = i;
		add(songinfo);
		songInfos.push(songinfo);

		songInfos_OriginalX.push(songinfo.group.x);
		songInfos_OriginalY.push(songinfo.group.y);
	}

	additonalText = new FlxText(675, 4750, 1000, '');
	additonalText.setFormat(Paths.font("shingo.otf"), 24, FlxColor.WHITE, FlxTextAlign.LEFT, FlxTextBorderStyle.OUTLINE, 0x880D090D);
	additonalText.borderSize = 3.5;
	add(additonalText);

	var thanksEN:String = "SPECIAL THANKS\n\nBlantados, Ame, TaeYai, 2DSleeping, Codename Engine, EggOverlord, TheRoyalTony, ChampionKnightEX, Zarky, Inkujira, AGgames, Matt_Does, siron_FNF, shinogami_hajime, Superskullz115, Syrup, Moro-Maniac, Nex_isDumb, heihua., deepseek, OrLavi\n\n\nCOPYRIGHT\n\nThis is a fan-made project and is NOT officially affiliated with Funkin' Crew, Magica Quartet, Aniplex & SHAFT.\nAll rights reserved.\nA Magical Friday Night: Vs Holy Quintet by Team HQ";

	// 简体中文版：把手游移植信息并到名单末尾，版权段也一并中文化
	var thanksCN:String = "移植与制作\n\n原作团队：HQteam\n底层引擎：Codename Engine\n手机版移植以及修改：qqqeb\n手机版移植辅助以及翻译：北鸢丶玄黎\n\n\n特别感谢\n\nBlantados, Ame, TaeYai, 2DSleeping, Codename Engine, EggOverlord, TheRoyalTony, ChampionKnightEX, Zarky, Inkujira, AGgames, Matt_Does, siron_FNF, shinogami_hajime, Superskullz115, Syrup, Moro-Maniac, Nex_isDumb, heihua., deepseek, OrLavi\n\n\n版权\n\n本作为同人作品，与 Funkin' Crew、Magica Quartet、Aniplex、SHAFT 均无官方关联。\n保留所有权利。\nA Magical Friday Night: Vs Holy Quintet by Team HQ";

	var thanksText:String = thanksEN;
	try
	{
		if (Options.language == 'zh-CN')
			thanksText = thanksCN;
	}
	catch (e:Any) {}

	additonalText.text = thanksText;

	bg_TopBanner = new FlxBackdrop(Paths.image('ui/common/border'), FlxAxes.X, 0, 0);
	add(bg_TopBanner);
	bg_TopBanner.velocity.set(5, 0);

	bg_BtmBanner = new FlxBackdrop(Paths.image('ui/common/border'), FlxAxes.X, 0, 0);
	add(bg_BtmBanner);
	bg_BtmBanner.flipY = true;
	bg_BtmBanner.velocity.set(-5, 0);
	bg_BtmBanner.y = FlxG.height - bg_BtmBanner.height;

	portrait = new FunkinSprite().loadGraphic(Paths.image('ui/credits/portraits/kixel'));
	portrait.scale.set(1.30, 1.30);
	portrait.updateHitbox();
	portrait.setPosition((FlxG.width - (portrait.width / 2)) * 0.7, bg_BtmBanner.y - portrait.height);
	portrait.y -= bg_BtmBanner.height;
	insert(members.indexOf(bg_BtmBanner), portrait);
	portrait.alpha = 0.0;

	changeSelection(0);

	// UNLOCK: ACHIEVEMENT - Thanks for Playing!
	if (GenUtil.isAchievementLocked('ThanksForPlaying'))
	{
		GenUtil.achievementUnlock('ThanksForPlaying');
	}
	
	addTouchPad('UP_DOWN', 'B');
	addTouchPadCamera();
}

function changeSelection(change:Int)
{
	if (change != 0)
		GenUtil.playUISound('move');

	cm_curSel = FlxMath.wrap(cm_curSel + change, 0, songInfos.length - 1);

	updatePortrait();

	curCredit = credits[cm_curSel];

	scroll_OffsetX = -25 * cm_curSel;
	scroll_OffsetY = 180 * cm_curSel;

	for (tween in scroll_Tweens)
	{
		tween?.cancel();
	}

	for (i in 0...songInfos.length)
	{
		if (songInfos[i].ID == cm_curSel)
			songInfos[i].selected = true;
		else
			songInfos[i].selected = false;

		scroll_Tweens.push(FlxTween.tween(songInfos[i].group, {x: songInfos_OriginalX[i] + scroll_OffsetX, y: songInfos_OriginalY[i] - scroll_OffsetY}, 0.5,
			{ease: FlxEase.expoOut}));
	}

	scroll_Tweens.push(FlxTween.tween(additonalText, {x: 725 + scroll_OffsetX, y: 4925 - scroll_OffsetY}, 0.5, {ease: FlxEase.expoOut}));
}

function updatePortrait()
{
	FlxTween.cancelTweensOf(portrait);
	portrait.alpha = 0.0;

	portrait.loadGraphic(Paths.image('ui/credits/portraits/' + credits[cm_curSel].imgName));
	portrait.scale.set(0.65, 0.65);
	portrait.updateHitbox();
	portrait.setPosition((FlxG.width - (portrait.width / 2)) * 0.7, bg_BtmBanner.y - portrait.height);

	portrait.x += 50;
	FlxTween.tween(portrait, {x: portrait.x - 50, alpha: 1.0}, 0.75, {ease: FlxEase.backOut});
}

function backSelection()
{
	GenUtil.playUISound('back');

	FlxG.switchState(new ModState("HQMainMenu"));
}

function update(elapsed:Float)
{
	if (canControl)
	{
		if (controls.UP_P)
			changeSelection(-1);
		else if (controls.DOWN_P)
			changeSelection(1);
	}

	if (controls.BACK)
	{
		backSelection();
	}
}
