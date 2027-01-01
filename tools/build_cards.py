# 全季 80 張卡片：文字與卡面都在這裡。python3 tools/build_cards.py [只重做這些卡片...]
# 特別卡有專屬插圖時，把直式圖放到 art/special/<卡片代號>.jpg 再執行，就會蓋掉暫代的組合圖
import sys,os,json,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import build_foil
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageEnhance
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..');OUT=R+'/assets';W,H=480,640
L=lambda n,crop=.6,dx=0,s=1.0,dy=0,flip=0,rot=0:(n,crop,dx,s,dy,flip,rot)
# 代號, 集, 來源, 星, 類別, 名稱, 角色, 文字, 背景, 圖層, 其他(tone 色調/fx 光效/dx 大圖位移/new 需要專屬插圖)
S,G='story','gacha';K2,K3,KS,K4,K5='練習卡','舞台卡','場景卡','特輯卡','奇蹟卡'
D=[
('card_kanade_00','e01',S,2,K2,'迷糊少女','星野奏','「小鳥在樹上……吃便當！」今天也唸錯課文了。','hallway',[L('kanade_day')],{}),
('card_kanade_01','e01',S,3,K3,'初登星光舞台','星野奏','第一次站上雲端舞台，心臟撲通撲通跳個不停！','stage_studio',[L('kanade_d1',.62)],{}),
('g01_pipo_busy','e01',G,2,K2,'王牌導播忙翻天','嗶啵','收視率要歸零了！……這句話他每天都會喊三次。','stage_studio',[L('pipo_panic',1,0,.86,-120)],{}),
('g01_pipo_daifuku','e01',G,2,K2,'大福時間','嗶啵','「我才不是大福，我是在『吃』大福！」','rehearsal_room',[L('pipo_daifuku',1,0,.86,-120)],{}),
('g01_rion_monitor','e01',G,2,K2,'雷達班長','白鳥璃音','誰沒交作業，她一眼就知道。','classroom',[L('rion_day_scold',.56)],{}),
('g01_spade','e01',G,3,K3,'高傲的黑貓導播','黑桃','「喵哼，業餘角色就別來湊熱鬧了喵。」','stage_rose',[L('spade_smug',1,0,.95,-110)],{}),
('g01_magic_tv','e01',G,3,KS,'沒插電的電視機','星野家客廳','那天傍晚 5:55，螢幕像水波一樣晃了起來。','cg_e01_magic_tv',[],{'dx':20}),
('g01_crown','e01',G,4,K4,'皇冠薔薇，登場','莉莉絲＆蜜兒＆小凪','什麼才叫做「真正的頂級舞台」？拭目以待吧。','stage_rose',[L('mieru_idle',.62,-128,.80,-10),L('nagi_idle',.62,136,.80,-10),L('lilith_idle',.60,0,.94)],{}),
('card_moe_01','e02',S,3,K3,'草莓旋律','桃井萌','快樂要乘以兩倍，變成雙層大聖代！','stage_candy',[L('moe_idle')],{}),
('card_mei_01','e02',S,3,K3,'薄荷節拍','桃井芽','平板在手，舞台機關全都難不倒她。','stage_candy',[L('mei_idle',.58)],{}),
('g02_hum','e02',G,2,K2,'走廊上的主打歌','星野奏','「把今晚的星光，全部送給——」「……星野奏。」','hallway',[L('kanade_day_panic',.6)],{}),
('g02_norun','e02',G,2,K2,'走廊禁止奔跑','白鳥璃音','點名板、眼鏡，還有一句怎麼躲都躲不掉的提醒。','hallway',[L('rion_day_scold',.42)],{}),
('g02_caramel','e02',G,2,K2,'焦糖味的導播','嗶啵','「棉花糖大砲那件事不要再提了！我身上還有焦糖味啦！」','stage_candy',[L('pipo_angry',1,0,.86,-120)],{}),
('g02_moe_button','e02',G,3,K3,'粉紅按鈕發射','桃井萌','「這次保證超級安全，又超級華麗！」','stage_candy',[L('moe_wave',.62,0,1,0)],{'fx':1}),
('g02_mei_code','e02',G,3,K3,'防摔模式，啟動','桃井芽','「我先調好程式，免得姊姊直接彈到天花板。」','rehearsal_room',[L('mei_jump',1,0,.98,-14)],{'fx':1}),
('g02_bubble','e02',G,4,K4,'泡泡派對','桃井萌＆桃井芽','草莓粉、薄荷綠，把煩惱通通變成泡泡飛走吧！','stage_candy',[L('moe_jump',.72,-92,.9,-10),L('mei_idea',.72,104,.88,-6)],{'fx':2,'new':1}),
('card_rion_01','e03',S,3,K3,'電光星鏡','里歐','墨鏡一閃，節拍就跟著加速。頻道的電音王牌。','stage_studio',[L('rion_idle',.56)],{}),
('card_lilith_01','e03',S,3,K3,'緋紅序曲','紅蓮莉莉絲','皇冠薔薇的隊長。對舞台的要求，永遠是滿分。','stage_rose',[L('lilith_idle')],{}),
('g03_homework','e03',G,2,K2,'作業全交齊','白鳥璃音','「妳今天總算把作業交齊了呢。」難得的點頭。','classroom',[L('rion_day_smile',.46)],{}),
('g03_cable','e03',G,2,K2,'小心電線','星野奏','「走路看前面。」一隻手穩穩拉住了她。','backstage_corridor',[L('kanade_d3',.98,0,.98,-10,0,-11)],{}),
('g03_secret_bag','e03',G,2,K2,'你什麼都沒看到喵','黑桃','紙袋裡滾出了一隻毛茸茸的粉紅兔子……','backstage_corridor',[L('bunny',1,118,.44,-96),L('spade_blush',1,-56,.82,-90)],{}),
('g03_mirror','e03',G,3,K3,'鏡子前的王牌','里歐','開播前，他總是一個人對著鏡子練習轉身。','rehearsal_room',[L('rion_d4',.5)],{'tone':'blue'}),
('g03_queen','e03',G,3,K3,'女王駕到','紅蓮莉莉絲＆黑桃','「吵死人的笨蛋大福，還不快把紅地毯鋪好喵！」','stage_rose',[L('lilith_idle',.42,34,1,0,1),L('spade_smug',1,-128,.42,-60)],{'fx':1}),
('g03_neon','e03',G,4,K4,'霓虹閃電','里歐＆星野奏','93％ 對 94％。只差 1％ 的不甘心，下次一定追上。','stage_studio',[L('kanade_d5',.74,-112,.78,-20),L('rion_d2',.72,56,1)],{'fx':2,'tone':'blue','new':1}),
('card_duet_01','e04',S,4,K4,'星光雙重奏','星野奏＆里歐','走偏了也沒關係，我會把妳拉回來的。','stage_studio',[L('kanade_d8',.62,-96,.9,0),L('rion_d4',.56,96,.98)],{'fx':2,'new':1}),
('g04_five','e04',G,2,K2,'第五次了','星野奏','想往左邊跳，右腳卻自己不聽話滑過去了。','rehearsal_room',[L('kanade_d6',.98,0,.98,-10,0,9)],{}),
('g04_step','e04',G,2,K2,'一、二、滑步、停','里歐','「不是『一、二、衝撞隊友、一起滾下舞台』！」','rehearsal_room',[L('rion_d2',.98,0,.98,-8)],{}),
('g04_fishfight','e04',G,2,K2,'搶魚乾大戰','嗶啵','「這兩個人湊在一起，就像貓跟狗搶魚乾啦！」','rehearsal_room',[L('pipo_panic',1,0,.92,-110,1)],{'tone':'blue'}),
('g04_resonance','e04',G,3,KS,'叮！雙卡共鳴','星光放送卡','在交會的那一拍，相信對方會接住妳。','stage_studio',[L('star_card',1,-84,.72,-150,0,14),L('star_card',1,84,.72,-150,1,-14)],{'fx':2}),
('g04_coach','e04',G,3,K3,'愛心特調教練','桃井萌＆桃井芽','「聽說這裡有兩隻正在吵架的小貓咪？」','rehearsal_room',[L('mei_jump',.62,104,.84,-8,1),L('moe_wave',.60,-88,.92)],{'fx':1}),
('g04_boots','e04',G,4,K4,'又踩到靴子了','星野奏＆里歐＆嗶啵','「對不起啦里歐！可是你轉身太快了嘛！」','rehearsal_room',[L('pipo_angry',1,0,.34,-420),L('kanade_d3',.8,-92,.86,-10,0,-7),L('rion_d1',.8,108,.88,-6,1,6)],{'new':1}),
('card_yu_01','e05',S,3,K3,'童話說書人','森野悠','翻開星空的第一頁，今晚想聽什麼故事呢？','stage_forest',[L('yu_idle')],{}),
('card_sara_01','e05',S,4,K4,'月下星光','月詠紗羅','第一代傳說歌姬。每一顆星星都有自己的光芒。','stage_forest',[L('sara_idle',.58)],{}),
('g05_tower','e05',G,2,KS,'比臉還高的鬆餅塔','星星糖鬆餅屋','整整一個禮拜都交齊作業的獎勵。','cafe_waffle',[L('pancake',1,0,.92,-110)],{}),
('g05_lady','e05',G,2,K2,'隔壁桌的大姊姊','月詠紗羅','「噓——這是我們之間的小秘密喔。」','cafe_waffle',[L('sara_day',.52)],{}),
('g05_replay','e05',G,2,K2,'松鼠很可愛','冰室凪','面無表情地吸著草莓牛奶，又看了一次重播。','living_room',[L('nagi_idle',.42,0,1,0,1)],{'tone':'night'}),
('g05_strawberry','e05',G,3,KS,'最後一顆王冠草莓','星野奏＆白鳥璃音','兩支叉子，同時停在半空中。','cg_e05_strawberry',[],{'fit':1}),
('g05_deer','e05',G,3,K3,'畫冊裡的朋友','森野悠','小鹿、松鼠、小鳥，全都是她一筆一筆畫出來的。','stage_forest',[L('yu_read',.62)],{'fx':1}),
('g05_waltz','e05',G,4,K4,'月光下的圓舞曲','月詠紗羅＆森野悠','給今天有點累的你，一首溫柔的晚安曲。','stage_forest',[L('yu_step',.68,-116,.82,-6),L('sara_float',.70,70,.98)],{'fx':2,'tone':'night','new':1}),
('card_mieru_01','e06',S,3,K3,'小惡魔節拍','琥珀蜜兒','跟不上我的速度，就把你的布丁全吃光喔！','stage_rose',[L('mieru_idle',.58)],{}),
('card_nagi_01','e06',S,3,K3,'冰晶鍵盤','冰室凪','話不多，但彈出來的旋律比誰都溫柔。','stage_rose',[L('nagi_idle',.58)],{}),
('g06_typhoon','e06',G,2,KS,'大嘴鳥颱風夜','星野家客廳','窗外呼呼呼，今天只剩這一台電視還連得上。','living_room_storm',[L('pipo_panic',1,-60,.42,-70)],{}),
('g06_power','e06',G,2,K2,'電力只剩 12％','嗶啵','「完了完了完了！撐不過兩分鐘啦！」','stage_studio',[L('pipo_panic',1,0,.9,-110)],{'tone':'night'}),
('g06_milk','e06',G,2,K2,'算妳及格','冰室凪','「……草莓牛奶，很好喝。妳的清唱，也不差。」','backstage_corridor',[L('nagi_sing',.58)],{}),
('g06_pudding','e06',G,3,K3,'布丁警告','琥珀蜜兒','「誰、誰是大好人啦！我是小惡魔系耶！」','stage_studio',[L('mieru_jump',1,0,1,-10)],{'fx':1}),
('g06_crystal','e06',G,3,K3,'冰晶旋律，展開','冰室凪','「清唱太單調了。我只是順手幫妳對音。」','stage_studio',[L('nagi_jump',.66)],{'fx':1,'tone':'blue'}),
('g06_spark','e06',G,4,K4,'雨夜裡的小小星火','星野奏＆蜜兒＆小凪','沒有電，但還有聲音、雙手，和這張卡片的微光。','cg_e06_blackout',[],{'dx':50}),
('card_suzu_01','e07',S,3,K3,'星火巫女','神樂鈴','咚咚咔！把疲勞全部變成吶喊的力氣吧！','stage_shrine',[L('suzu_idle',.62)],{}),
('card_kanade_fest','e07',S,4,K4,'祭典煙火','星野奏','把煩惱通通炸成星星雨！','stage_shrine',[L('kanade_d8',.6)],{'fx':2,'new':1}),
('g07_poster','e07',G,2,K2,'星光超級畫圖模式','星野奏','「星空撈金魚」的海報，十分鐘就完成了！','classroom',[L('kanade_day_brave',.46)],{}),
('g07_wayhome','e07',G,2,K2,'不小心路過客廳','白鳥璃音','「那個小奏……好像越來越耀眼了呢。」','street_sunset',[L('rion_day_blush',.6)],{}),
('g07_festcat','e07',G,2,K2,'祭典之夜喵','黑桃','「最華麗的煙火，當然是我們皇冠薔薇的喵！」','stage_shrine',[L('spade_idle',1,0,.9,-110)],{}),
('g07_takoyaki','e07',G,3,K3,'神社家的女兒','神樂鈴','平常最喜歡敲太鼓，還有吃章魚燒！','stage_shrine',[L('suzu_beat',.60)],{}),
('g07_guitar','e07',G,3,K3,'紅蓮之火','紅蓮莉莉絲','「有意思。那就一起把今晚的夜空點燃吧！」','stage_shrine',[L('lilith_idle',.46,0,1,0,1)],{'fx':1}),
('g07_dondon','e07',G,4,K4,'咚咚咔！煙火上天','神樂鈴＆星野奏','「星火夏日祭，開演啦——！」','stage_shrine',[L('kanade_d5',.95,-116,.72,-40),L('suzu_jump',.86,64,1.02,-6)],{'fx':2,'new':1}),
('card_crown_01','e08',S,4,K4,'皇冠三重奏','莉莉絲＆蜜兒＆小凪','99.9％。連空氣都在聽她們的話。','stage_rose',[L('mieru_jump',.86,-126,.78,-30),L('nagi_jump',.86,128,.80,-24),L('lilith_idle',.50,0,.98)],{'fx':2,'new':1}),
('card_kanade_ssr','e08',S,5,K5,'星光覺醒','星野奏','不再害怕結巴、不再害怕跌倒。照亮夜空的奇蹟星光！','stage_studio',[L('burst',1,0,1.1,-60),L('kanade_d7',.68)],{'fx':3,'new':1}),
('g08_drink','e08',G,2,K2,'遞過來的運動飲料','里歐','「再一次。練到閉著眼睛都能合拍為止。」','backstage_corridor',[L('rion_d1',.5)],{}),
('g08_meow','e08',G,2,K2,'一百年也追不上喵','黑桃','「喵哈哈哈哈！99.9％！」','stage_studio',[L('spade_smug',1,0,.9,-120,1)],{'fx':1}),
('g08_warmcard','e08',G,2,KS,'微微發熱的卡片','星光放送卡','它只會飛向害羞、卻想讓人微笑的孩子。','rehearsal_room',[L('star_card',1,0,.8,-140,0,8)],{'fx':1,'tone':'night'}),
('g08_wings','e08',G,3,K3,'女王的左右手','琥珀蜜兒＆冰室凪','一個負責最快的節拍，一個負責最酷的音色。','stage_studio',[L('nagi_sing',.62,100,.90),L('mieru_sing',.62,-88,.94)],{'fx':1}),
('g08_mail','e08',G,3,K3,'神秘的簡訊','月詠紗羅','「等感謝祭結束後，再把這個大驚喜告訴大家吧。」','backstage_corridor',[L('sara_day',.40,0,1,0,1)],{'tone':'night'}),
('g08_exam','e08',G,4,K4,'最後的考官','月詠紗羅','「把心裡最真實的光芒，唱給我聽了嗎？」','stage_studio',[L('sara_open',.62,30,1),L('star_card',1,-138,.36,-330,0,14)],{'fx':2,'tone':'night','new':1}),
('card_reveal_01','e09',S,4,K4,'秘密曝光','星野奏＆白鳥璃音','「白、白鳥班長？！」「星、星野奏？！」','cg_e09_reveal',[],{'fit':1}),
('card_lilith_02','e09',S,4,K4,'反差少女','紅蓮莉莉絲','「兔子布偶的事，給我保密到死！」','rehearsal_room',[L('lilith_idle',.46,24,1),L('bunny',1,-104,.50,-30)],{'new':1}),
('g09_morning','e09',G,2,K2,'嘿嘿，里歐♪','星野奏','「說好在學校不准叫那個名字的！」','classroom',[L('kanade_day_brave',.58)],{'fx':1}),
('g09_hole','e09',G,2,K2,'想挖個地洞','白鳥璃音','「我平常還對妳講那麼多耍帥的台詞……啊啊啊！」','backstage_corridor',[L('rion_self',.42,0,1)],{}),
('g09_bunny','e09',G,2,KS,'女王的充電器','粉紅皇冠兔子','戴著小皇冠，每天負責聽女王說真心話。','rehearsal_room',[L('bunny',1,0,.86,-120)],{'fx':1}),
('g09_true','e09',G,3,K3,'摘下墨鏡','白鳥璃音','「讓大家看看，我們真正的合奏！」','stage_studio',[L('rion_self',.62)],{'fx':1}),
('g09_run','e09',G,3,K3,'原來坐在我前面','星野奏＆白鳥璃音','走廊上追著作業跑，放學後追著星星跳。','hallway',[L('rion_day_scold',.6,100,.94),L('kanade_day_panic',.6,-84,.86)],{'fx':1}),
('g09_fifty','e09',G,4,K4,'第五十遍轉身','紅蓮莉莉絲','沒有觀眾的排練室，她比誰都更愛這個舞台。','rehearsal_room',[L('lilith_idle',.95,0,.99,-6,1,-5)],{'fx':1,'tone':'night','new':1}),
('card_twin_ssr','e10',S,5,K5,'感謝祭雙星','星野奏＆白鳥璃音','「我們一直當『星光雙星』喔！」','cg_e10_twin',[],{}),
('card_all_ssr','e10',S,5,K5,'星光大合唱','十位偶像','照亮全城的星光，永遠不會落幕——謝謝大家！','stage_studio',
 [L('suzu_jump',.6,-186,.50,-250),L('yu_step',.6,-98,.50,-262),L('sara_open',.55,0,.56,-262),L('mei_idea',.6,98,.50,-262),L('moe_wave',.6,186,.50,-250),
  L('mieru_sing',.62,-168,.62,-20),L('nagi_sing',.62,170,.62,-20),L('lilith_idle',.6,-92,.66,-10),L('rion_self',.6,92,.66,-10),L('kanade_d1',.56,0,.74,0)],{'fx':3,'new':1}),
('g10_truce','e10',G,2,K2,'今天休戰','嗶啵＆黑桃','一顆草莓大福，一人一半。只有今天喔！','backstage_corridor',[L('pipo_daifuku',1,-92,.60,-130),L('spade_idle',1,104,.60,-110)],{'fx':1}),
('g10_cry','e10',G,2,K2,'才沒有哭喵','黑桃','「這、這是煙火太亮了喵！」','stage_studio',[L('spade_blush',1,0,.9,-110)],{}),
('g10_sunset','e10',G,2,K2,'放學後的約定','星野奏＆白鳥璃音','「明天放學後，舞台上見！」','street_sunset',[L('rion_day_smile',.62,-96,.94),L('kanade_day_shy',.6,96,.92)],{}),
('g10_relay','e10',G,3,K3,'開場接力','小萌＆悠悠＆阿鈴','泡泡、小鹿、大太鼓，暖場就衝上 96％！','stage_studio',[L('moe_jump',.72,-128,.80,-20),L('suzu_beat',.66,130,.80,-16),L('yu_step',.62,0,.92)],{'fx':2}),
('g10_invite','e10',G,3,KS,'深夜的邀請函','星野家客廳','電視機自己亮了起來，好像又有新的故事……','cg_e10_invite',[],{'dx':-30}),
('g10_heritage','e10',G,4,K4,'傳承的星光','月詠紗羅＆小奏＆璃音','「這座舞台的魔法，就交給妳們了。」','cg_e10_heritage',[],{}),
('card_season_1','all','complete',5,K5,'第一季全紀念','星光秘密頻道','收集到全部 79 張的你，就是頻道最重要的一顆星星。','stage_studio',[L('burst',1,0,1.05,-70),L('brooch',1,0,.8,-150)],{'fx':3}),
]
A={}
def im(n):
    if n not in A:
        for d in('chars','props','ui'):
            p=f'{OUT}/{d}/{n}.webp'
            if os.path.exists(p): A[n]=Image.open(p).convert('RGBA');break
        A[n]=A[n].crop(A[n].getchannel('A').point(lambda v:255 if v>16 else 0).getbbox())
    return A[n]
def rr(ins,rad):
    m=Image.new('L',(W*2,H*2));ImageDraw.Draw(m).rounded_rectangle((ins*2,ins*2,(W-ins)*2-1,(H-ins)*2-1),rad*2,fill=255);return m.resize((W,H),Image.LANCZOS)
def cover(b,dx=0):
    s=max(H/b.height,W/b.width);b=b.resize((math.ceil(b.width*s),math.ceil(b.height*s)),Image.LANCZOS);x=min(max((b.width-W)//2+dx,0),b.width-W);return b.crop((x,0,x+W,H))
TONE={'night':((.40,.42,.66),(12,12,38)),'blue':((.72,.88,1.08),(0,14,40))}
def picture(cid,bg,layers,o):
    sp=f'{R}/art/special/{cid}.jpg'
    if os.path.exists(sp): return cover(Image.open(sp).convert('RGB')).convert('RGBA')
    cg=bg.startswith('cg_');b=Image.open(f'{OUT}/{"cg" if cg else "bg"}/{bg}.webp').convert('RGB')
    if o.get('fit'):   # 橫式大圖要看到左右兩個人：上下補模糊底
        c=cover(b).filter(ImageFilter.GaussianBlur(14));w=b.resize((W*132//100,int(b.height*W*1.32/b.width)),Image.LANCZOS);w=w.crop(((w.width-W)//2,0,(w.width+W)//2,w.height));m=Image.new('L',w.size,255);d=np.asarray(m).copy();n=40;d[:n]=np.linspace(0,255,n)[:,None];d[-n:]=np.linspace(255,0,n)[:,None];c.paste(w,(0,120),Image.fromarray(d));return c.convert('RGBA')
    b=cover(b,o.get('dx',0))
    if not cg:b=b.filter(ImageFilter.GaussianBlur(1.6))
    if 'tone' in o:
        k,a=TONE[o['tone']];b=Image.fromarray(np.clip(np.asarray(b,float)*np.array(k)+np.array(a),0,255).astype(np.uint8))
    b=b.convert('RGBA')
    if cg:return b
    lt=Image.new('RGBA',(W,H),(255,255,255,0));d=ImageDraw.Draw(lt);fx=o.get('fx',0)
    for i in range(14):
        a=math.radians(-90+(i-6.5)*13);d.polygon([(W/2,H*.5),(W/2+900*math.cos(a-.045),H*.5+900*math.sin(a-.045)),(W/2+900*math.cos(a+.045),H*.5+900*math.sin(a+.045))],fill=(255,255,255,34+fx*16))
    if not bg.startswith('living_room'):b.alpha_composite(lt.filter(ImageFilter.GaussianBlur(3)));
    rg=np.random.default_rng(sum(map(ord,cid)))
    def stars(n,lo,hi,al):
        for _ in range(n):
            p=im(['ico_star','note_star','note_heart'][rg.integers(3)]);z=int(rg.integers(lo,hi));q=p.resize((z,max(1,int(z*p.height/p.width))),Image.LANCZOS).rotate(int(rg.integers(-30,30)),expand=True,resample=Image.BICUBIC);q.putalpha(q.getchannel('A').point(lambda v:int(v*al)));side=rg.random()<.5
            x=int(rg.integers(14,110) if side else rg.integers(W-150,W-60));b.alpha_composite(q,(x,int(rg.integers(20,H-190))))
    if fx:stars(4+fx*3,22,40,.75)
    for n,crop,dx,s,dy,flip,rot in layers:
        c=im(n);c=c.crop((0,0,c.width,int(c.height*crop)));k=min((H-96)/c.height,W*1.02/c.width)*s;c=c.resize((int(c.width*k),int(c.height*k)),Image.LANCZOS)
        if flip:c=c.transpose(Image.FLIP_LEFT_RIGHT)
        if rot:c=c.rotate(rot,expand=True,resample=Image.BICUBIC)
        if o.get('tone')=='night' and n not in('star_card','burst'):
            q=np.asarray(c).astype(float);q[...,:3]=q[...,:3]*np.array([.84,.84,1.0]);c=Image.fromarray(q.astype(np.uint8),'RGBA')
        px=(W-c.width)//2+dx;py=H-24-c.height+dy;sh=Image.new('RGBA',c.size,(60,20,90,255));sh.putalpha(c.getchannel('A').point(lambda v:v*3//5))
        if n!='burst':
            q=Image.new('RGBA',(W,H));q.paste(sh,(px+6,py+8),sh);b.alpha_composite(q.filter(ImageFilter.GaussianBlur(9)))
        q=Image.new('RGBA',(W,H));q.paste(c,(px,py),c);b.alpha_composite(q)
    if fx>1:stars(fx,34,56,.95)
    return b
def glitter(o,stars,cid):      # 5 星金粉、4 星銀粉：越靠近邊緣越多，臉的位置留乾淨
    rg=np.random.default_rng(sum(map(ord,cid))+7);gold=stars==5;pal=[(255,214,92),(255,238,170),(255,190,60),(255,250,220)] if gold else [(226,236,250),(255,255,255),(196,214,240),(232,226,250)]
    K=3;g=Image.new('RGBA',(W*K,H*K),(0,0,0,0));d=ImageDraw.Draw(g);n=0
    while n<2600:
        x,y=rg.random(2);q=((x-.5)/.5)**2*1.0+((y-.40)/.60)**2*.9;w=np.clip((q-.42)/.75,0,1)**1.4+.02
        if rg.random()>w:continue
        n+=1;z=rg.choice([1.0,1.4,1.9,2.6],p=[.45,.32,.17,.06])*K/2*1.15;c=pal[rg.integers(4)];X,Y=x*W*K,y*H*K;d.ellipse([X-z,Y-z,X+z,Y+z],fill=(*c,int(rg.integers(120,250))))
    m=0
    while m<36:
        x,y=rg.random(2);q=((x-.5)/.5)**2+((y-.40)/.60)**2*.9
        if q<.75 or rg.random()>.8:continue
        m+=1;z=rg.uniform(5,15)*K*(1.25 if gold else 1);X,Y=x*W*K,y*H*K;t=z*.13;c=pal[3 if m%2 else 1];d.polygon([(X,Y-z),(X+t,Y-t),(X+z,Y),(X+t,Y+t),(X,Y+z),(X-t,Y+t),(X-z,Y),(X-t,Y-t)],fill=(*c,240))
    g=g.resize((W,H),Image.LANCZOS);gl=g.filter(ImageFilter.GaussianBlur(3));o.alpha_composite(gl);o.alpha_composite(g)
def card(cid,stars,o):
    y=np.linspace(0,1,H)[:,None];al=np.clip((y-.72)/.28,0,1)*205;o.alpha_composite(Image.fromarray(np.dstack([np.full((H,W),70),np.full((H,W),30),np.full((H,W),110),np.repeat(al,W,1)]).astype(np.uint8),'RGBA'))
    if stars>3:glitter(o,stars,cid)
    cc=np.array({2:[(214,226,240),(150,170,200)],3:[(255,236,170),(222,160,70)],4:[(236,242,252),(170,186,222),(250,250,255),(214,170,236)],5:[(255,206,84),(255,244,190),(255,176,190),(255,226,130),(186,170,255),(255,240,170)]}[stars],float)
    t=np.linspace(0,1,W+H);p=(np.sin(t*9)*.5+.5)*(len(cc)-1);i=np.minimum(p.astype(int),len(cc)-2);r=cc[i]*(1-(p-i))[:,None]+cc[i+1]*(p-i)[:,None];gx,gy=np.meshgrid(np.arange(W),np.arange(H))
    o.alpha_composite(Image.fromarray(np.dstack([r[gx+gy],np.asarray(ImageChops.subtract(rr(0,30),rr(13,20)))]).astype(np.uint8),'RGBA'))
    for a,bb,c2 in((2,29,(255,255,255,170)),(12,20,(120,70,60,150))):
        z=ImageChops.subtract(rr(a,bb),rr(a+2,bb-1));q=Image.new('RGBA',(W,H),c2);q.putalpha(z.point(lambda v:v*c2[3]//255));o.alpha_composite(q)
    st=im('ico_star');st=st.resize((46,int(46*st.height/st.width)),Image.LANCZOS)
    for i in range(stars): o.alpha_composite(st,(int(W/2-stars*23+i*46),H-76))
    o.putalpha(ImageChops.multiply(o.getchannel('A'),rr(0,30)));o.save(f'{OUT}/cards/{cid}.webp',quality=86,method=4)
if __name__=='__main__':
    only=sys.argv[1:];only=[c[0] for c in D if c[3]==4] if only==['4'] else only;ids=[c[0] for c in D];assert len(ids)==len(set(ids))==80,len(ids)
    for e in range(1,11):
        g=sorted(c[3] for c in D if c[1]==f'e{e:02}' and c[2]==G);assert g==[2,2,2,3,3,4],(e,g)
    for c in D:
        if only and c[0] not in only:continue
        if c[3]==4:      # 4 星：閃箔卡
            def big(ins):
                m=Image.new('L',(1200,1600));ImageDraw.Draw(m).rounded_rectangle((ins*2,ins*2,1199-ins*2,1599-ins*2),(36-ins)*2,fill=255);return m
            build_foil.build(c[0],ids.index(c[0])+1,c[5],c[6],c[9],im,big)
        else:card(c[0],c[3],picture(c[0],c[8],c[9],c[10]))
    with open(R+'/data/cards_db.json','w',encoding='utf-8') as f:
        f.write('{"cards":[\n'+',\n'.join(json.dumps(dict(zip(('id','ep','src','stars','kind','name','who','text'),c)),ensure_ascii=False) for c in D)+'\n]}\n')
    print(len(D),'張；等專屬插圖：',[c[0] for c in D if c[10].get('new') and not os.path.exists(f'{R}/art/special/{c[0]}.jpg')])
