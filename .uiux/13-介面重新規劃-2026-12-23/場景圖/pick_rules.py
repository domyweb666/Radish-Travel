# 站名配場景圖：人手挑過的字，和 Python 版的挑圖規則（ios 那份是 RadishCore/ScenePick.swift，兩邊要一樣）。
# 比對字的底稿在 scenes*.py 的 WORDS；這裡只寫「哪些字要改規矩」。改完跑 python export_app.py，會重出 JSON 並把測試題跑一遍。
import math
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent

# ---------- 57 個城市在哪 ----------
# 順序照 城市與地標.json。(國碼, [(緯度, 經度)…], 其他叫法)。一個城市包含好幾處的，每一處一個點
CITIES = [
    ("JP", [(35.68, 139.76), (35.63, 139.88)], "東京都/千葉/Tokyo"),
    ("JP", [(26.21, 127.68), (26.60, 127.95)], "沖繩/沖繩縣/那霸/Okinawa/Naha"),
    ("JP", [(34.69, 135.50)], "大阪市/大阪府/Osaka"),
    ("KR", [(35.16, 129.06)], "부산/Busan"),
    ("KR", [(37.57, 126.98)], "서울/Seoul"),
    ("TH", [(13.75, 100.50), (14.35, 100.57), (13.41, 100.00)], "Bangkok/กรุงเทพมหานคร"),
    ("HK", [(22.30, 114.17)], "Hong Kong"),
    ("JP", [(43.06, 141.35), (41.77, 140.73), (43.40, 142.43), (43.77, 142.37), (42.46, 141.17)], "北海道/小樽/函館/富良野/Sapporo/Hokkaido"),
    ("JP", [(33.59, 130.40), (33.88, 130.88), (33.28, 131.45), (32.75, 129.87)], "北九州/大分/長崎/別府/由布院/Fukuoka"),
    ("JP", [(35.01, 135.76)], "京都市/京都府/宇治/Kyoto"),
    ("CN", [(31.23, 121.48)], "Shanghai"),
    ("MO", [(22.19, 113.54)], "Macau/Macao"),
    ("KR", [(33.45, 126.55)], "濟州島/제주/Jeju"),
    ("JP", [(35.17, 136.90), (34.49, 136.71)], "犬山/伊勢/Nagoya"),
    ("SG", [(1.29, 103.85)], "Singapore"),
    ("TH", [(18.79, 98.99)], "Chiang Mai"),
    ("VN", [(10.78, 106.70)], "西貢/Ho Chi Minh City/Saigon"),
    ("VN", [(16.05, 108.22), (15.88, 108.33)], "會安/Da Nang/Hoi An"),
    ("VN", [(10.22, 103.97)], "Phu Quoc"),
    ("JP", [(35.50, 138.76)], "河口湖/富士山/富士河口湖/Kawaguchiko"),
    ("JP", [(36.14, 137.25), (36.26, 136.91), (36.58, 137.60), (36.25, 137.64)], "高山市/白川鄉/立山/上高地/Takayama"),
    ("JP", [(35.44, 139.64), (35.32, 139.55), (35.23, 139.02)], "橫濱市/鎌倉/箱根/Yokohama/Kamakura/Hakone"),
    ("JP", [(38.27, 140.87), (38.25, 140.34), (38.37, 141.06)], "仙台市/松島/山形/Sendai"),
    ("JP", [(34.69, 135.20), (34.82, 134.69)], "神戶市/姬路/Kobe/Himeji"),
    ("JP", [(32.80, 130.71), (32.88, 131.10)], "熊本市/阿蘇/Kumamoto"),
    ("JP", [(34.69, 135.80)], "奈良市/Nara"),
    ("TH", [(12.93, 100.88)], "芭提雅/Pattaya"),
    ("ID", [(-8.45, 115.20)], "峇里/巴厘島/Bali/烏布/Ubud"),
    ("MY", [(3.14, 101.69)], "Kuala Lumpur"),
    ("CN", [(39.91, 116.40)], "北京市/Beijing"),
    ("CN", [(24.48, 118.09), (24.60, 117.05)], "Xiamen"),
    ("JP", [(34.34, 134.05), (34.48, 134.23)], "高松市/香川/小豆島/Takamatsu"),
    ("JP", [(34.39, 132.46)], "廣島市/宮島/Hiroshima"),
    ("JP", [(24.80, 125.28)], "宮古島市/Miyakojima"),
    ("CN", [(29.56, 106.55), (29.70, 105.72)], "Chongqing"),
    ("CN", [(30.66, 104.07), (29.55, 103.77), (33.26, 103.92)], "樂山/九寨溝/Chengdu"),
    ("CN", [(24.88, 102.83), (25.60, 100.25), (26.87, 100.23), (27.83, 99.71)], "昆明/大理/麗江/香格里拉/Yunnan/Kunming/Dali/Lijiang"),
    ("US", [(40.76, -73.98)], "New York/NYC"),
    ("KR", [(35.87, 128.60), (35.84, 129.21)], "대구/경주/Daegu/Gyeongju"),
    ("VN", [(21.03, 105.85), (20.95, 107.07)], "下龍灣/Hanoi/Hà Nội/Ha Long"),
    ("US", [(34.05, -118.24)], "Los Angeles"),
    ("US", [(37.78, -122.42)], "San Francisco/三藩市"),
    ("CN", [(29.12, 110.48), (27.95, 109.60)], "鳳凰/Zhangjiajie"),
    ("CN", [(30.27, 120.16), (31.30, 120.58)], "杭州/蘇州/Hangzhou/Suzhou"),
    ("TH", [(7.89, 98.39)], "普吉島/Phuket"),
    ("TH", [(19.91, 99.83)], "Chiang Rai"),
    ("VN", [(12.24, 109.19)], "Nha Trang"),
    ("VN", [(11.94, 108.44)], "Da Lat/Dalat"),
    ("PH", [(10.32, 123.89), (9.65, 123.85)], "宿霧/宿務/薄荷島/Cebu/Bohol"),
    ("AU", [(-33.87, 151.21)], "悉尼/Sydney"),
    ("TR", [(41.01, 28.97), (38.64, 34.83), (37.92, 29.12)], "伊斯坦堡/伊斯坦布爾/卡帕多奇亞/Istanbul/Cappadocia"),
    ("AE", [(25.20, 55.27), (24.45, 54.38)], "迪拜/阿布達比/Dubai/Abu Dhabi"),
    ("FR", [(48.86, 2.35), (48.64, -1.51)], "Paris"),
    ("GB", [(51.51, -0.13), (51.18, -1.83)], "London"),
    ("IT", [(41.90, 12.50)], "Rome/Roma"),
    ("CZ", [(50.08, 14.43), (48.81, 14.31)], "Praha/Prague"),
    ("KH", [(13.36, 103.86)], "吳哥/Siem Reap"),
]

# ---------- 地標 ----------
# 沒有畫自己的圖、共用種類圖的地標：編號 → 種類圖代號（城市與地標.json 只寫了「種類清單 X 區」的那些）
SHARED = dict(x.split(":") for x in """
01-04:a_crossing 06-05:b_railmarket 07-02:c_peak 07-07:c_tram 08-07:a_lavender 09-04:a_yatai 10-03:a_kinkaku 10-06:a_slope
12-02:c_senado 15-01:b_merlion 15-02:b_skypark 15-03:b_supertree 15-08:b_shophouse 17-02:b_postoffice 28-03:b_laketemple
28-04:b_splitgate 28-05:b_terrace 28-07:b_volcano 29-01:b_twintower 29-02:b_rainbowstairs 30-02:c_redgate 30-03:c_altar
30-06:c_hutong 31-05:c_tulou 35-01:c_stilts 35-02:c_monorail 36-04:c_pools 38-02:e_empire 38-03:e_brooklyn 42-01:e_goldengate
43-01:c_pillars 44-02:c_westlake 44-07:c_watertown 46-01:b_whitetemple 46-06:c_teafield 49-01:b_chocohills 50-01:e_opera
50-02:e_harbourarch 51-03:e_cappadocia 52-01:e_burj 52-02:e_sailhotel 53-01:d_eiffel 53-02:d_arc 53-03:d_louvre 54-01:d_bigben
54-02:d_eye 54-03:d_towerbridge 54-07:d_stonehenge 55-01:d_colosseum 55-02:d_trevi 56-01:d_stonebridge 57-01:b_angkor
""".split())

# 沒有圖的兩個：當代藝術品，畫圖那一輪決定不畫
NO_ART = {"03-08", "32-04"}

# 這些字別的城市也有，或太普通：只有那個城市（和同國家附近）的那一趟才算。寫繁體就好，簡體日文會一起整理
NEAR_ONLY = """
彩虹大橋/Rainbow Bridge/台場/美國村/American Village/國際通/玉泉洞/空中庭園展望台/反橋/膠囊列車/藍線公園/Blue Line Park/Sky Capsule/龍頭山公園/電影殿堂/Cinema Center
大皇宮/Grand Palace/Emerald Buddha/臥佛寺/Reclining Buddha/四面佛/大鞦韆/Giant Swing/王權大樓/王權大廈/中銀大廈/Bank of China Tower/BOC Tower/廟街/Temple Street/Temple Street Night Market
紅磚廳舍/赤れんが庁舎/赤レンガ庁舎/Red Brick Office/青い池/Canal City/千本鳥居/Senbon Torii/Phoenix Hall/渡月橋/Togetsukyo/Togetsu-kyo/飾り山笠
外灘/The Bund/和平飯店/石庫門/環球金融中心/放生橋/Fangsheng Bridge/媽祖閣/聖方濟各聖堂/聖方濟各教堂/Chapel of St. Francis Xavier/St. Francis Xavier Church/威尼斯人度假村
柱狀節理/주상절리/未來塔/水的宇宙船/水の宇宙船/金鯱/雨漩渦/Rain Vortex/佛牙寺/Buddha Tooth Relic/蘇丹回教堂/蘇丹清真寺/Sultan Mosque/Masjid Sultan/榴槤殼/雙龍寺
人民委員會大樓/獨立宮/統一宮/Independence Palace/Reunification Palace/粉紅教堂/金融塔/龍橋/Dragon Bridge/來遠橋/Japanese Covered Bridge/Japanese Bridge/五行山/大理石山/Marble Mountains/Marble Mountain/玄空洞/靈應寺/Lady Buddha
跨海纜車/香島/日落小鎮/Sunset Town/親吻橋/吻橋/Kiss Bridge/Grand World/Bamboo Legend/護國寺/星星沙灘/Star Beach
忠靈塔/天空鳥居/天空の鳥居/Tenku no Torii/大石公園/Oishi Park/高山老街/雪牆/雪壁/室堂/Alpine Route/河童橋/Kappa Bridge/Kappabashi Bridge/Kappa-bashi/善鄰門/善隣門/Zenrinmon/Cosmo World/コスモワールド/Sea Candle/シーキャンドル/黑蛋/黑玉子/黒たまご/平和鳥居/平和の鳥居/Heiwa no Torii
松島/松島灣/Matsushima/五大堂/青葉城/Aoba Castle/御釜/Okama/Okama Crater/七夕吹流/Snow Monsters/美利堅公園/金之湯/金の湯/Kin no Yu/川崎世界/銀杏城/加藤神社/興福寺/真理寺/四方水上市場/四區水上市場/七珍佛/Buddha Mountain
海神廟/默迪卡廣場/獨立118/昆明湖/十七孔橋/Seventeen-Arch Bridge/Summer Palace/鳥巢/Bird's Nest/國家體育場/日光岩/晃岩/Sunlight Rock/八卦樓/風琴博物館/芙蓉樓/芙蓉湖
橄欖公園/オリーブ公園/Olive Park/希臘風車/天使之路/天使的散步道/Angel Road/Angel's Road/エンジェルロード/金刀比羅宮/金毘羅/琴平宮/高松城/海上鳥居/和平紀念公園/平和記念公園/Peace Memorial Park/Peace Memorial Museum/平和記念資料館/彌山/獅子岩展望台/岩國城/偃月橋
來福士/Raffles City/朝天門/解放碑/Liberation Monument/武侯祠/錦里/安瀾橋/安瀾索橋/安順橋/藍月谷/Blue Moon Valley/崇聖寺/Three Pagodas/石林/Stone Forest/紅嘴鷗
Times Square/中央公園/Central Park/Bow Bridge/熨斗區/Vessel/哈德遜廣場/83 塔/83 Tower/八公山/防川市場/龜塔/Turtle Tower/玉山祠/Ngoc Son Temple/聖若瑟教堂/St. Joseph's Cathedral/Saint Joseph Cathedral/Temple of Literature/Văn Miếu/火車街/Train Street/巴亭廣場
Pacific Park/Disneyland Park/Disneyland Resort/環球影城/惡魔島/漁人碼頭/Fisherman's Wharf/39 號碼頭/Pier 39/叮噹車/叮當車/Cable Car Museum/天門洞/天門山/通天大道/大峽谷玻璃橋/沱江跳岩/芙蓉鎮
小瀛洲/Three Pools/飛來峰/虎丘/藍廟/Blue Temple/金色鐘樓/Golden Clock Tower/金三角/Golden Triangle/Black House Museum/占婆塔/珍珠島/珍珠樂園/Hòn Tre/石頭教堂/Nhà thờ Núi/Christ the King Cathedral/香塔/沉香塔/Agarwood Tower/瘋狂屋/瘋狂旅館/Crazy House
雞教堂/公雞教堂/Chicken Church/林園廣場/林圓廣場/林苑廣場/靈福寺/碎瓷寺/碎玻璃寺/聖嬰大教堂/聖嬰聖殿/處女島/Virgin Island/墨寶/冰山泳池/Icebergs Pool/三姐妹岩/三姊妹岩/藍山國家公園/Three Sisters/Blue Mountains/Echo Point/回聲角/月神樂園/月神公園/Luna Park
藍色清真寺/Blue Mosque/聖索菲亞/大市集/大巴扎/大巴札/Grand Bazaar/地下水宮/地下水宮殿/棕櫚島/未來博物館/Museum of the Future/沙漠衝沙/杜拜衝沙/衝沙/沙漠獵遊/沙漠巡航/Desert Safari/Dune Bashing/聖心堂/Sacré-Cœur/Sacré-Coeur/Versailles/聖保羅大教堂/聖保羅座堂/St Paul's Cathedral/Saint Paul's Cathedral
萬神殿/Pantheon/黃金巷/Golden Lane/天文鐘/跳舞的房子/跳舞房子/Dancing House/女王宮/Tomb Raider Temple/熱帶植物園/希拉波利斯
"""

# WORDS 沒收、那個城市會打的叫法。前面加 = 的要整個站名就是這幾個字才算（地名太大，後面接別的就不是它了）。
# 加 + 的哪個城市都算（別的地方沒有同名的）；沒加的只有那個城市附近算
MORE = {
    "01-03": "=淺草", "01-04": "=澀谷/=Shibuya/+澀谷路口", "01-06": "+東京駅舎", "01-08": "迪士尼/ディズニー/Disney/Disneyland/+迪士尼海洋/+ディズニーシー", "01-10": "=台場",
    "03-04": "環球影城/Universal Studios/ユニバーサル/+USJ", "04-01": "=海雲臺/=해운대/海雲臺沙灘", "04-02": "甘川/감천",
    "05-01": "+景福宮/+경복궁/+Gyeongbokgung", "05-02": "+首爾塔/+南山塔/+남산타워/+N서울타워/+Seoul Tower", "05-03": "+北村韓屋/+북촌한옥마을/+Bukchon",
    "05-04": "+樂天世界塔/+롯데월드타워/+Lotte World Tower/+Seoul Sky", "05-05": "+東大門設計廣場/+동대문디자인플라자/+Dongdaemun Design Plaza/DDP",
    "05-06": "+漢江公園/+한강공원/+Hangang Park", "05-07": "+廣藏市場/+廣場市場/+광장시장/+Gwangjang Market", "05-08": "+星空圖書館/+별마당/+Starfield Library",
    "05-09": "+崇禮門/+숭례문/+Sungnyemun/=南大門", "05-10": "=明洞/=명동/=Myeongdong/=Myeong-dong",
    "06-02": "鄭王寺/Wat Arun", "06-05": "美功鐵道市場/美功市場", "07-02": "太平山/=山頂/The Peak", "07-04": "迪士尼/Disneyland", "07-08": "昂坪",
    "10-03": "金閣/鹿苑寺", "10-04": "=嵐山/嵐山竹林/竹林の小径", "10-06": "二年坂/三年坂/二三年坂", "11-01": "=外灘", "11-07": "迪士尼/Disneyland",
    "18-03": "=會安/會安古城/會安老街", "18-04": "日本橋/日本廊橋", "18-05": "粉紅教堂", "18-07": "美溪/My Khe", "20-01": "=河口湖/富士山/Mount Fuji",
    "21-01": "白川鄉/合掌村", "22-01": "紅磚倉庫/赤レンガ倉庫/Red Brick Warehouse", "22-02": "=港未來", "22-03": "中華街/Chinatown", "26-01": "=奈良/奈良公園的鹿",
    "28-01": "=海神廟", "28-04": "蘭普揚寺/天堂之門", "28-07": "巴杜爾", "29-01": "雙子塔/雙子星/國油", "29-07": "天后宮", "30-02": "故宮/午門/=紫禁城",
    "41-05": "迪士尼/Disneyland/迪士尼樂園", "41-06": "環球影城/Universal Studios", "44-02": "西湖/斷橋/蘇堤/West Lake", "47-04": "龍山寺",
    "53-01": "=鐵塔", "53-04": "聖母院/Notre-Dame", "54-01": "國會大廈", "54-03": "塔橋", "55-01": "競技場", "42-01": "金門橋",
}

# ---------- 種類圖 ----------
# 種類圖不收的字：太短會切到別的詞、別的城市有同名的地標，或英文太普通
KIND_DROP = """
故宮/午門/西湖/蘇堤/West Lake/國油/讚岐/矢場/沙海/古橋/大董/신사/타코/반미/운해/판다/음반/หาด/B&B/Non La/creek/sunset/sundown/gobi/Lone Pine/Inari/Notre-Dame Cathedral
"""
# 種類圖要整個站名就是它才算的字
KIND_WHOLE = "花屋/和室/石庭/斜塔/東寺/桂林/宜家/성문/펜션/루지/Sakura/Coconut/Guilin/Petra/Boots"

# WORDS 沒收的種類字。首爾那 30 種本來沒有比對字，在這裡給。= 同上
MORE_KIND = {
    "street": "老街/old street", "hanok": "韓屋/한옥/hanok", "palace": "昌德宮/德壽宮/昌慶宮/창덕궁/덕수궁/창경궁",
    "fort": "水原華城/수원화성/南漢山城/남한산성", "hanbok": "韓服/한복/hanbok", "museum": "博物館/博物院/美術館/museum/ミュージアム/박물관/미술관/พิพิธภัณฑ์/bảo tàng",
    "books": "書店/書局/蔦屋/誠品/bookstore/bookshop/本屋/서점", "stage": "劇場/劇院/音樂劇/theatre/theater/musical/シアター/극장/뮤지컬",
    "market": "市場/市集/market/시장/ตลาด/chợ", "stall": "路邊攤/小吃攤/포장마차", "tteok": "炒年糕/떡볶이/tteokbokki",
    "soup": "蔘雞湯/人蔘雞/雪濃湯/解酒湯/牛骨湯/湯飯/部隊鍋/豆腐鍋/삼계탕/설렁탕/국밥/부대찌개/순두부/samgyetang",
    "grill": "烤肉/燒肉/燒烤/韓牛/和牛/五花肉/焼肉/yakiniku/BBQ/barbecue/갈비/삼겹살/한우", "feast": "韓定食/한정식/韓式料理/韓國料理",
    "chicken": "炸雞/fried chicken/치킨/から揚げ/唐揚げ/肯德基/KFC", "fine": "fine dining/法式餐廳/法國餐廳/法式料理/法國料理/フレンチ",
    "cafe": "咖啡/珈琲/coffee/cafe/café/コーヒー/カフェ/카페/커피/กาแฟ/คาเฟ่/cà phê/星巴克/Starbucks/スターバックス",
    "beer": "啤酒/beer/brewery/taproom/ビール/맥주", "shop": "商店街/購物街/地下街/shopping street/UNIQLO/無印良品/MUJI", "ring": "戒指",
    "kpop": "應援/偶像/K-POP/케이팝", "coaster": "遊樂園/主題樂園/雲霄飛車/花屋敷/Hanayashiki/amusement park/theme park/遊園地/놀이공원/에버랜드/愛寶樂園/Everland/樂天世界/롯데월드/Lotte World/環球影城/Universal Studios",
    "spa": "汗蒸幕/三溫暖/sauna/サウナ/찜질방/사우나", "park": "公園/공원/สวนสาธารณะ/công viên", "river": "大橋/대교", "boat": "遊船/遊湖/遊河/划船/クルーズ/cruise/boat tour/유람선/크루즈",
    "a_udon": "讚岐烏龍", "a_tonkatsu": "矢場とん", "a_takoyaki": "타코야키/타코야끼", "a_gyudon": "松屋/Matsuya",
    "a_conbini": "=全家/全家便利/全家超商/711/7-11/セブンイレブン/セブン-イレブン/ファミリーマート/ローソン/편의점/세븐일레븐/GS25/萊爾富/=小七/羅森",
    "c_raft": "桂林山水/桂林陽朔", "c_westlake": "杭州西湖", "f_burger": "麥當勞/McDonald's/マクドナルド/맥도날드/摩斯漢堡/モスバーガー/Shake Shack/hamburger",
    "f_cocktail": "酒吧", "f_bakery": "麵包/パン屋さん", "f_cake": "甜點店", "dessert": "甜點", "f_noodles": "麵線/麵屋", "pho": "Pho",
    "h_hotel": "渡假飯店/度假飯店", "mall": "高島屋/伊勢丹/三越/PARCO/LaLaport/ららぽーと", "h_furniture": "宜家家居", "h_oldgate": "古城牆",
    "torii": "=신사", "aquarium": "江之島水族館", "g_castle": "Disneyland", "massage": "SPA 按摩", "onsen": "溫泉街", "h_fishmarket": "海鮮市場", "nightmarket": "觀光夜市",
}
# 只有吃的站（種類是吃的、咖啡）才算的字：漢堡也是德國的城市
KIND_EAT = {"f_burger": "漢堡/burger"}
# 不是吃的站才算的字：在香港、中國「飯店」「酒店」也可能是吃飯的地方
KIND_NOT_EAT = {"h_hotel": "飯店/酒店/旅館/旅店/inn"}

# 吃的喝的那些種類。站的種類是吃的、名字又寫了吃什麼，就用吃的圖，不用旁邊那個地標的（例：道頓堀的一蘭）
FOOD = """
a_udon a_soba a_tempura a_tonkatsu a_unagi a_kaisendon a_takoyaki a_yakitori a_gyudon a_curry a_omurice a_sukiyaki a_shabu a_kaiseki
a_bento a_onigiri a_dango a_taiyaki a_kakigori a_sake a_soda b_tomyum b_somtam b_mangorice b_thaitea b_chickenrice b_springroll b_phin
b_bakkutteh b_laksa b_satay b_chillicrab c_duck c_xlb c_pullnoodle c_lamb c_mapo c_jianbing c_gaiwan c_hktea c_bolo c_eggtart c_siumei
c_boba c_beefnoodle c_saltchicken d_pretzel d_fondue sushi ramen izakaya matcha okonomi padthai pho banhmi hotpot dimsum dessert seafood
tteok soup grill feast chicken fine cafe beer
""".split()

# 遮掉的詞：跟它重疊、又沒把它整個包進去的比對字不算（「大阪城市」不是大阪城，「第一蘭園」不是一蘭）
MASK = "城市/果園區/浪花市/櫻花市/雪花市/棉花市/第一/竹林寺/竹林院/便宜/中國油/上午/大石庭園/昭和室"
# 站名有這些字就不是地標本身，是旁邊的旅館、車站。地標自己的名字就有的不算（帆船飯店、東京車站）
ASIDE = """
飯店/酒店/旅館/旅店/民宿/青旅/青年旅舍/公寓/ホテル/ゲストハウス/호텔/게스트하우스/호스텔/โรงแรม/khách sạn/hotel/hostel/inn/guesthouse/guest house/homestay/apartment/apartments/residence
車站/火車站/地鐵站/捷運站/電車站/公車站/停車場/駐車場/bus stop/parking/metro station/subway station
"""
# 站名最後是這些字，一樣當成旁邊的
ASIDE_END = "站/駅/역/station/店/支店/本店/分店/門市"

HOME_KM = 80   # 離資料裡那個城市這麼近，就是那個城市
NEAR_KM = 200  # 同一個國家、這麼近以內，算附近（這趟自己收得更遠的照那趟）
FOLD_MIN = 5   # 去掉重音符號再比，要這麼長才行：短的會配錯（phố 是街，phở 才是河粉）


# ---------- 整理站名 ----------

def _same():
    s = (HERE / "繁簡日對照.txt").read_text("utf8").replace("\n", "")
    return {s[i]: s[i + 1] for i in range(0, len(s), 2)}


SAME = _same()
SPECIAL = {"đ": "d", "ð": "d", "ł": "l", "ø": "o", "ı": "i", "ß": "ss", "æ": "ae", "œ": "oe"}
# 這些文字字和字中間不空格，用「包含」比；其他的（英文、希臘文、阿拉伯文…）要整個字
SOLID = [(0x0E00, 0x0EFF), (0x1000, 0x109F), (0x1100, 0x11FF), (0x1780, 0x17FF), (0x3005, 0x3007), (0x3040, 0x30FF), (0x31F0, 0x31FF),
         (0x3400, 0x9FFF), (0xAC00, 0xD7AF), (0xF900, 0xFAFF), (0x20000, 0x3FFFF)]


def solid(cp):
    return any(a <= cp <= b for a, b in SOLID)


def fold(s):
    """去掉重音符號"""
    out = "".join(SPECIAL.get(c, c) for c in unicodedata.normalize("NFD", s) if not 0x300 <= ord(c) <= 0x36F)
    return unicodedata.normalize("NFC", out)


def flat(s):
    return unicodedata.normalize("NFKC", s).lower()


def squash(s):
    """→ (字, 每個字前面能不能切)。只留字母、數字和附在上面的符號"""
    text, cut = "", []
    gap = True
    last = None
    for c in s:
        if unicodedata.category(c)[0] not in "LMN":
            gap = True
            continue
        c = SAME.get(c, c)
        kind = solid(ord(c))
        cut.append(gap or kind or last != kind)
        text += c
        gap, last = False, kind
    cut.append(True)
    return text, cut


def key(s):
    """比對字存檔的樣子"""
    return squash(flat(s))[0]


# ---------- 挑圖 ----------

def km(a, b):
    """大圓距離，公里"""
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dl = math.radians(b[1] - a[1])
    h = math.sin((p2 - p1) / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * 6371 * math.asin(min(1, math.sqrt(h)))


LANDS = {"HK": "CN", "MO": "CN"}  # 香港、澳門跟旁邊的城市算同一區


def land(cc):
    cc = (cc or "").upper()
    return LANDS.get(cc, cc)


class Picker:
    """data 是 export_app.py 做好的 scene-words.json"""

    def __init__(self, data):
        self.data = data
        self.index = {}
        order = 0
        for i, m in enumerate(data["marks"]):
            for rule in ("all", "near", "only"):
                for w in m.get(rule, []):
                    order = self._add(w, ("mark", i, rule), order)
        for i, m in enumerate(data["kinds"]):
            for rule in ("all", "only", "eat", "notEat"):
                for w in m.get(rule, []):
                    order = self._add(w, ("kind", i, rule), order)
        for rule in ("mask", "aside", "asideEnd"):
            for w in data[rule]:
                order = self._add(w, (rule, 0, rule), order)

    def _add(self, w, what, order):
        self.index.setdefault(w[0], []).append((w, what, order))
        return order + 1

    def hits(self, names):
        """→ [(文字編號, 起, 迄, 字, 是什麼, 順序)]"""
        out = []
        t = 0
        for name in names:
            a = flat(name)
            b = fold(a)
            for text, least in ((a, 1), (b, FOLD_MIN)) if b != a else ((a, 1),):
                s, cut = squash(text)
                for i in range(len(s)):
                    if not cut[i]:
                        continue
                    for w, what, order in self.index.get(s[i], ()):
                        j = i + len(w)
                        if len(w) < least or not s.startswith(w, i) or not cut[j]:
                            continue
                        if what[2] == "only" and len(w) != len(s):
                            continue
                        if what[0] == "asideEnd" and j != len(s):
                            continue
                        out.append((t, i, j, w, what, order))
                t += 1
        return out

    def home(self, city):
        """(最近的那個城市或 None, 附近城市的集合)"""
        if not city:
            return None, set()
        cities = self.data["cities"]
        name = key(city.get("name", ""))
        named = next((i for i, c in enumerate(cities) if name and name in c["names"]), None)
        lat, lng = city.get("lat", 0), city.get("lng", 0)
        if lat == 0 and lng == 0:
            return named, set()
        here = land(city.get("cc"))
        reach = max(NEAR_KM, city.get("reach") or 0)
        far = [min(km((lat, lng), p) for p in c["at"]) if not here or land(c["cc"]) == here else math.inf for c in cities]
        best = min(range(len(cities)), key=lambda i: far[i])
        home = named if named is not None and far[named] <= reach else (best if far[best] <= HOME_KM else None)
        return home, {i for i, d in enumerate(far) if d <= reach}

    def pick(self, names, cat=None, city=None):
        eats = cat in ("eat", "cafe")
        home, near = self.home(city)
        marks, kinds = self.data["marks"], self.data["kinds"]
        live, masks, aside = [], [], []
        for h in self.hits(names):
            what = h[4]
            if what[0] == "mask":
                masks.append(h)
            elif what[0] in ("aside", "asideEnd"):
                aside.append(h)
            elif what[0] == "mark":
                c = marks[what[1]]["c"]
                if what[2] == "all" or c == home or c in near:
                    live.append(h)
            elif not (what[2] == "eat" and not eats) and not (what[2] == "notEat" and eats):
                live.append(h)
        def covers(a, b): return a[0] == b[0] and a[1] <= b[1] and b[2] <= a[2]
        def crosses(a, b): return a[0] == b[0] and a[1] < b[2] and b[1] < a[2]
        live = [h for h in live if not any(crosses(h, m) and not covers(h, m) for m in masks)]
        # 被更長的比對字整個包住的不算：「巴拿山纜車」是纜車，不是佛手橋
        live = [h for h in live if not any(covers(o, h) and o[2] - o[1] > h[2] - h[1] for o in live)]
        mine = [h for h in live if h[4][0] == "mark"]
        kind = [h for h in live if h[4][0] == "kind"]
        if eats:
            food = [h for h in kind if kinds[h[4][1]].get("food")]
            if food:
                return kinds[self._last(food)[4][1]]["s"]
        # 旁邊的旅館、車站、分店，不是地標本身
        aside = [a for a in aside if not any(covers(h, a) for h in mine)]
        side = [h for h in kind if any(covers(h, a) for a in aside)]
        if side:
            return kinds[self._last(side)[4][1]]["s"]
        if aside:
            mine = []
        tiers = (
            [h for h in mine if marks[h[4][1]]["c"] == home],
            [h for h in mine if marks[h[4][1]]["c"] in near],
            [h for h in mine if h[4][2] == "all"],
        )
        for tier in tiers:
            if tier:
                return self._mark(tier)
        return kinds[self._last(kind)[4][1]]["s"] if kind else None

    def _mark(self, hits):
        """最長的；一樣長的取先寫的；還是分不出來就不配"""
        size = max(h[2] - h[1] for h in hits)
        best = [h for h in hits if h[2] - h[1] == size]
        first = min((h[0], h[1]) for h in best)
        arts = {self.data["marks"][h[4][1]]["s"] for h in best if (h[0], h[1]) == first}
        return arts.pop() if len(arts) == 1 else None

    @staticmethod
    def _last(hits):
        """最長的；一樣長的取後面寫的（「竹林咖啡」是咖啡），再一樣就照資料的順序"""
        return min(hits, key=lambda h: (-(h[2] - h[1]), h[0], -h[1], h[5]))
