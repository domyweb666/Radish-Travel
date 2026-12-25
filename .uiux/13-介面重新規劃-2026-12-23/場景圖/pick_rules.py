# 站名配場景圖：人手挑過的字，和 Python 版的挑圖規則（ios 那份是 RadishCore/ScenePick.swift，兩邊要一樣）。
# 比對字的底稿在 scenes*.py 的 WORDS；這裡只寫「哪些字要改規矩」。改完跑 python export_app.py，會重出 JSON 並把測試題跑一遍。
import math
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent

# ---------- 97 個城市在哪 ----------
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
    # 58 起是 2026-12-25 補的
    ("TW", [(25.03, 121.56), (25.17, 121.44), (25.05, 121.77), (25.21, 121.69)], "Taipei/臺北/新北/新北市/New Taipei/淡水/平溪/瑞芳/野柳"),
    ("TW", [(25.13, 121.74), (24.75, 121.75)], "Keelung/Yilan/基隆/宜蘭/頭城/礁溪/羅東"),
    ("TW", [(23.98, 121.61), (24.16, 121.62)], "Hualien/太魯閣/秀林"),
    ("TW", [(22.76, 121.14), (22.66, 121.49), (22.05, 121.54)], "Taitung/臺東/綠島/蘭嶼/池上/鹿野"),
    ("TW", [(23.57, 119.58), (24.44, 118.33), (26.16, 119.95)], "Penghu/Kinmen/Matsu/澎湖/金門/馬祖/馬公/七美/南竿/北竿"),
    ("TW", [(24.99, 121.30), (24.80, 120.97), (24.56, 120.82)], "桃園/新竹/苗栗/桃園市/新竹市/新竹縣/苗栗縣/大溪/內灣/三義/Taoyuan/Hsinchu/Miaoli"),
    ("TW", [(24.15, 120.67), (24.08, 120.54)], "台中/臺中/台中市/臺中市/彰化/彰化縣/鹿港/Taichung/Changhua"),
    ("TW", [(23.86, 120.91), (24.06, 121.16), (23.67, 120.80), (23.96, 120.97)], "南投/南投縣/日月潭/清境/溪頭/埔里/合歡山/Nantou/Sun Moon Lake/Puli"),
    ("TW", [(23.48, 120.45), (23.51, 120.80)], "嘉義/嘉義市/嘉義縣/阿里山/奮起湖/Chiayi/Alishan"),
    ("TW", [(22.99, 120.20)], "臺南/台南市/臺南市/安平/Tainan"),
    ("TW", [(22.63, 120.30), (22.89, 120.48)], "高雄市/左營/旗津/旗山/美濃/Kaohsiung"),
    ("TW", [(22.67, 120.49), (21.95, 120.80), (22.34, 120.37)], "屏東/屏東縣/墾丁/恆春/小琉球/琉球鄉/Pingtung/Kenting/Hengchun/Xiaoliuqiu"),
    ("JP", [(36.56, 136.66), (36.88, 136.75), (37.39, 136.90)], "能登/輪島/石川/Kanazawa/Noto/Ishikawa"),
    ("JP", [(36.65, 138.19), (36.24, 137.97), (36.35, 138.60), (36.25, 137.64)], "長野/松本/輕井澤/軽井沢/上高地/Nagano/Matsumoto/Karuizawa/Kamikochi"),
    ("JP", [(31.59, 130.56), (31.24, 130.64), (30.36, 130.53)], "鹿兒島/鹿児島/指宿/屋久島/Kagoshima/Ibusuki/Yakushima"),
    ("JP", [(40.82, 140.74), (40.60, 140.47), (40.47, 140.88)], "青森/弘前/十和田/Aomori/Hirosaki/Towada"),
    ("JP", [(36.75, 139.60), (36.62, 138.60), (36.32, 139.00), (36.55, 139.88)], "日光/草津/群馬/栃木/宇都宮/Nikko/Kusatsu/Gunma/Tochigi"),
    ("JP", [(33.84, 132.77), (33.56, 133.53), (34.07, 134.55), (32.99, 132.93), (33.88, 133.84)], "松山/高知/德島/徳島/愛媛/鳴門/Matsuyama/Kochi/Tokushima/Ehime"),
    ("JP", [(35.50, 134.24), (35.47, 133.05), (35.37, 132.75), (35.57, 135.19), (35.68, 135.29)], "鳥取/島根/松江/出雲/宮津/伊根/Tottori/Shimane/Matsue/Izumo/Amanohashidate/Ine"),
    ("ES", [(41.39, 2.17)], "巴塞羅那/巴塞隆拿/Barcelona"),
    ("AT", [(48.21, 16.37), (47.80, 13.05), (47.56, 13.65)], "薩爾斯堡/薩爾茨堡/哈爾施塔特/哈修塔特/Vienna/Wien/Salzburg/Hallstatt"),
    ("IT", [(43.77, 11.26), (43.72, 10.40), (44.13, 9.68)], "翡冷翠/佛羅倫薩/比薩/五漁村/Florence/Firenze/Pisa/Cinque Terre"),
    ("IT", [(45.44, 12.33), (45.46, 9.19)], "威尼斯/米蘭/Venice/Venezia/Milan/Milano"),
    ("NL", [(52.37, 4.90)], "贊斯堡/庫肯霍夫/Amsterdam"),
    ("HU", [(47.50, 19.04)], "Budapest"),
    ("CH", [(46.69, 7.86), (47.05, 8.31), (46.02, 7.75)], "瑞士/因特拉肯/茵特拉根/琉森/盧森/盧塞恩/策馬特/格林德瓦/Switzerland/Interlaken/Lucerne/Luzern/Zermatt/Grindelwald"),
    ("IS", [(64.15, -21.94), (63.42, -19.01), (64.05, -16.18)], "雷克雅維克/維克/Iceland/Reykjavik/Reykjavík/Ísland"),
    ("PT", [(38.72, -9.14), (41.15, -8.61)], "里斯本/波多/波圖/Lisbon/Lisboa/Porto"),
    ("ES", [(40.42, -3.70), (37.18, -3.60), (37.39, -5.99)], "馬德里/格拉納達/塞維亞/塞維利亞/Madrid/Granada/Sevilla/Seville/Andalucía"),
    ("GR", [(37.98, 23.73), (36.42, 25.43)], "雅典/聖托里尼/聖多里尼/Athens/Santorini/Αθήνα"),
    ("AU", [(-37.81, 144.96), (-38.66, 143.10), (-38.49, 145.24)], "Melbourne/墨尔本/大洋路/Great Ocean Road/菲利普島/Phillip Island"),
    ("NZ", [(-45.03, 168.66), (-43.53, 172.64), (-36.85, 174.76), (-44.67, 167.93), (-37.87, 175.68)], "Queenstown/Christchurch/Auckland/皇后镇/基督城/奧克蘭/奥克兰/米佛峽灣/瑪塔瑪塔"),
    ("CA", [(49.28, -123.12), (51.18, -115.57), (43.65, -79.38), (43.09, -79.08)], "Vancouver/Banff/Toronto/Niagara Falls/温哥华/班夫/多倫多/多伦多/尼加拉"),
    ("CN", [(34.27, 108.95), (34.48, 110.08)], "Xi'an/Xian/西安市/華山/华山"),
    ("CN", [(32.06, 118.80)], "Nanjing/南京市"),
    ("CN", [(36.07, 120.38), (45.80, 126.53)], "Qingdao/Harbin/青岛/哈尔滨"),
    ("CN", [(25.27, 110.29), (24.78, 110.49)], "Guilin/Yangshuo/桂林市/阳朔"),
    ("EG", [(30.04, 31.24), (29.98, 31.13), (25.70, 32.64)], "Cairo/Giza/Luxor/开罗/吉薩/盧克索/卢克索"),
    ("US", [(41.88, -87.63), (36.11, -115.17), (47.61, -122.33)], "Chicago/Las Vegas/Seattle/拉斯维加斯/賭城/西雅图"),
    ("IN", [(28.61, 77.21), (27.18, 78.01), (26.92, 75.79)], "Delhi/New Delhi/Agra/Jaipur/新德里/斋浦尔"),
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
自由廣場/紅樓劇場/陽明山/地熱谷/七星潭/九曲洞/燕子口步道/崇德步道/匯德步道/綠島燈塔/Green Island Lighthouse/花瓶岩/花瓶石/Vase Rock/東門城/迎曦門/扇形車庫/扇形機関庫/Roundhouse/觀山牧區/溪頭/大學池/武嶺/石門山步道/神木車站/林百貨/四草/四草濕地
龍虎塔/蓮池潭/佛光山/佛館/佛陀紀念館/Buddha Museum/Fo Guang Shan/Pier-2/美濃/愛河/愛之船/Love River/Love Pier/龍磐
白絲瀑布/白糸の滝/Shiraito Falls/Shiraito Waterfall/Shiraito no Taki/松山城/石川門/菱櫓/鼓門/沈下橋/沉下橋/Chinkabashi/千里濱/千里浜/善光寺/Zenkoji/Zenko-ji/雪猴公園/Snow Monkey Park/随神門/櫻島/Sakurajima/Sakura-jima/磯庭園/陽明門/Yomeimon/湯畑/Yubatake/かずら橋/Kazurabashi/伊根/傘松公園
哥德區/哥特區/Gothic Quarter/美景宮/麗城宮/觀景宮/聖史蒂芬大教堂/聖史蒂芬主教座堂/史蒂芬大教堂/St. Stephen's Cathedral/St Stephen's Cathedral/Stephansplatz/領主廣場/米開朗基羅廣場/蒙特羅索/聖馬可廣場/聖馬可大教堂/聖馬可教堂/聖馬可大殿/聖馬可鐘樓/St. Mark's Square/St Mark's Square
St. Mark's Basilica/St Mark's Basilica/鏈子橋/鎖鏈橋/Chapel Bridge/Blue Lagoon/藍潟湖/藍色潟湖/Glacier Lagoon/鑽石沙灘/貝倫區/路易一世/路易一世橋/路易一世大橋/Alhambra/赫內拉利費宮
大洋路/Twelve Apostles/12 Apostles/布萊頓海灘/彩虹小屋/彩色沙灘小屋/高空彈跳橋/AJ Hackett/天空塔/蒸汽鐘/Steam Clock/馬蹄瀑布/Horseshoe Falls/大慈恩寺/永寧門/長樂門/鐘鼓樓廣場/華山西峰/華山北峰/Hua Shan/夫子廟/烏衣巷/Fuzimiao/前海棧橋/棧橋景區/回瀾閣/聖索菲亞教堂/象山景區
人面獅身/獅身人面像/Great Sphinx/三桅帆船/長街夜景/印度門/India Gate
川越/Kawagoe/時之鐘/時の鐘/藏造老街/蔵造りの町並み/高尾山/水路閣/南禪寺/Nanzen-ji/Nanzenji/鴨川/Kamogawa/Kamo River/一力亭/音樂盒堂/オルゴール堂/大館/阿拉伯街/Arab Street/小印度/Little India/龐畢度/龐比度/蓬皮杜/Pompidou/Centre Pompidou/高線公園/空中鐵道公園/High Line/The High Line/Highline Park
Shinkyō/Shinkyo Bridge/Iso Garden/Belvedere Palace/巨木群棧道/Toki no Kane/聖伯多祿/聖彼得/聖伯多祿教堂/聖彼得教堂
"""

# WORDS 沒收、那個城市會打的叫法。前面加 = 的要整個站名就是這幾個字才算（地名太大，後面接別的就不是它了）。
# 加 + 的哪個城市都算（別的地方沒有同名的）；沒加的只有那個城市附近算
MORE = {
    "01-03": "=淺草", "01-04": "=澀谷/=Shibuya/+澀谷路口", "01-06": "+東京駅舎", "01-08": "迪士尼/ディズニー/Disney/Disneyland/+迪士尼海洋/+ディズニーシー", "01-10": "=台場",
    "03-02": "固力果看板/固力果招牌/固力果廣告/固力果跑者/固力果跑跑人/=固力果/格力高看板/格力高廣告牌/グリコサイン/グリコ看板/Glico Sign/Glico Man/Glico Running Man", "03-03": "=新世界", "03-04": "大阪影城/日本影城/超級任天堂世界/Super Nintendo World/環球影城/Universal Studios/ユニバーサル/+USJ", "04-01": "=海雲臺/=해운대/海雲臺沙灘", "04-02": "甘川/감천",
    "05-01": "+景福宮/+경복궁/+Gyeongbokgung", "05-02": "+首爾塔/+南山塔/+남산타워/+N서울타워/+Seoul Tower", "05-03": "北村韓屋",
    "05-04": "+樂天世界塔/+롯데월드타워/+Lotte World Tower/+Seoul Sky", "05-05": "+東大門設計廣場/+동대문디자인플라자/+Dongdaemun Design Plaza/DDP",
    "05-07": "廣場市場", "05-08": "+星空圖書館/+별마당/+Starfield Library",
    "05-09": "+崇禮門/+숭례문/+Sungnyemun/=南大門", "05-10": "=明洞/=명동/=Myeongdong/=Myeong-dong",
    # 街區只有整個站名是它才算：「聖水洞 Dior」是店，不是那間老工廠
    "05-12": "=益善洞/=익선동/=Ikseon-dong/=Ikseondong/益善洞韓屋/益善洞散步", "05-16": "=弘大/=홍대/=Hongdae", "05-17": "=聖水洞/=성수동/=Seongsu-dong/=Seongsudong/=聖水/聖水洞散步",
    # 國立現代美術館還有果川、德壽宮、清州館，長得不一樣，名字後面接別館的不算
    "05-20": "中央博物館/=국중박", "05-22": "=國立現代美術館/=국립현대미술관/=MMCA/國立現代美術館首爾",
    "06-02": "鄭王寺/Wat Arun", "06-05": "美功鐵道市場/美功市場", "07-02": "太平山/=山頂/The Peak", "07-04": "迪士尼/Disneyland", "07-08": "昂坪",
    "10-03": "金閣/鹿苑寺", "10-04": "=嵐山/嵐山竹林/竹林の小径", "10-06": "二年坂/三年坂/二三年坂", "11-01": "=外灘", "11-07": "迪士尼/Disneyland",
    "18-03": "=會安/會安古城/會安老街", "18-04": "日本橋/日本廊橋", "18-05": "粉紅教堂", "18-07": "美溪/My Khe", "20-01": "=河口湖/富士山/Mount Fuji",
    "21-01": "白川鄉/合掌村", "22-01": "紅磚倉庫/赤レンガ倉庫/Red Brick Warehouse", "22-02": "=港未來", "22-03": "中華街/Chinatown", "26-01": "=奈良/奈良公園的鹿",
    "28-01": "=海神廟", "28-04": "蘭普揚寺/天堂之門", "28-07": "巴杜爾", "29-01": "雙子塔/雙子星/國油", "29-07": "天后宮", "30-02": "故宮/午門/=紫禁城",
    "41-05": "迪士尼/Disneyland/迪士尼樂園", "38-04": "時代廣場", "41-06": "環球影城/Universal Studios/超級任天堂世界/Super Nintendo World", "44-02": "西湖/斷橋/蘇堤/West Lake", "47-04": "龍山寺",
    "53-01": "=鐵塔", "53-04": "聖母院/Notre-Dame", "53-05": "蒙馬特", "02-08": "波之上宮/波之上神宮", "54-01": "國會大廈", "54-03": "塔橋", "55-01": "競技場", "42-01": "金門橋",
    # 2026-12-25 補的地標
    "01-12": "+竹下通", "01-13": "=代官山/=Daikanyama/蔦屋書店 代官山", "01-16": "=川越/=Kawagoe/川越老街/川越一番街/川越小江戶/川越一日遊/川越散步/=小江戶", "03-11": "=心齋橋/=Shinsaibashi/心齋橋筋/Shinsaibashisuji", "03-12": "=阿倍野",
    "06-11": "唐人街/中國城/Chinatown/耀華力路", "07-12": "Ladies Market/=通菜街", "11-09": "=南京路/=南京東路/南京路步行街", "15-11": "=牛車水/=Chinatown/牛車水唐人街",
    "38-10": "=DUMBO", "38-11": "蘇活區/=蘇活", "40-09": "+三谷碧洞/陸龍灣/Ninh Binh",
    "58-02": "=101/101 觀景台/101 大樓/=Taipei 101", "58-03": "象山/象山步道", "58-06": "故宮/故宮博物院", "58-07": "大稻埕", "58-08": "=華山/=Huashan/華山文創園區/華山酒廠/華山大草原", "58-09": "=北投/=新北投",
    "58-10": "=漁人碼頭/=情人橋/=淡水", "58-12": "平溪/=十分", "58-15": "貓空/Maokong", "58-16": "=Yangmingshan", "58-17": "=Bitan", "59-01": "正濱", "60-01": "+太魯閣/+Taroko/燕子口/砂卡礑/白楊步道/長春祠", "61-01": "=池上/池上大坡池", "61-03": "=多良",
    "61-05": "=綠島/=Green Island", "62-02": "=跨海大橋", "61-04": "鹿野高台/鹿野熱氣球", "62-03": "風獅爺", "64-02": "=歌劇院/國家歌劇院", "64-05": "=逢甲/逢甲商圈", "67-06": "=鹽山", "65-01": "向山遊客中心/日潭/月潭/水社", "66-01": "阿里山林業鐵路",
    "67-02": "熱蘭遮", "68-05": "佛陀紀念館", "68-06": "駁二特區/棧貳庫/棧二庫/KW2", "69-01": "=墾丁燈塔",
    "70-01": "+兼六園", "70-03": "=金澤站", "71-03": "野猿公苑/猴子泡湯", "71-05": "戶隱",
    # 埋在熱砂裡的那張，別的城市有砂浴也能用
    "72-04": "=屋久島", "09-05": "=門司港", "11-05": "=武康路", "11-06": "=新天地", "40-05": "=文廟", "72-03": "+砂浴/+沙浴/+砂風呂/+砂湯/+熱砂浴/+Sand Bath", "73-02": "睡魔", "74-01": "=東照宮", "74-02": "華嚴瀑布", "74-03": "=草津", "74-04": "神橋", "76-02": "=出雲", "76-04": "舟屋",
    "78-01": "國家歌劇院/維也納歌劇院", "79-01": "=百花大教堂/聖母百花", "79-03": "老橋", "79-04": "舊宮", "80-04": "米蘭主教堂/=Duomo", "81-04": "=國家博物館/=國立博物館", "82-01": "國會大廈", "82-03": "鏈橋/鍊橋/Chain Bridge",
    "83-05": "少女峰/Jungfrau", "84-02": "間歇泉", "84-03": "藍湖/Blue Lagoon", "84-04": "哈爾格林姆", "84-05": "黑沙灘/Black Sand Beach", "84-06": "冰河湖",
    "88-03": "=Brighton Beach", "88-05": "企鵝歸巢/看企鵝", "90-02": "蒸汽鐘", "91-02": "=城牆/=古城牆/=明城牆", "91-03": "鐘樓/鐘鼓樓", "91-04": "華山", "92-02": "夫子廟", "93-01": "=棧橋", "93-02": "索菲亞教堂",
    "94-01": "=象山", "95-01": "獅身人面/Sphinx", "96-05": "太空針塔",
}

# ---------- 種類圖 ----------
# 種類圖不收的字：太短會切到別的詞、別的城市有同名的地標，或英文太普通
KIND_DROP = """
故宮/午門/西湖/蘇堤/West Lake/國油/讚岐/矢場/沙海/古橋/大董/신사/타코/반미/운해/판다/음반/หาด/B&B/Non La/creek/sunset/sundown/gobi/Lone Pine/Inari/Notre-Dame Cathedral
達摩/daruma/だるま/ダルマ/象山步道/Camp Nou/Ponte Vecchio/哈爾施塔特/哈修塔特/Hallstatt/里亞托橋/Ponte di Rialto/Rialto Bridge/加拿大國家電視塔/CN Tower/奧克蘭天空塔/Auckland Sky Tower/人面獅身/Sphinx/西嶽華山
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
    "beer": "啤酒/beer/brewery/taproom/ビール/맥주", "i_arcade": "商店街", "shop": "購物街/地下街/shopping street/UNIQLO/無印良品/MUJI", "ring": "戒指",
    "kpop": "應援/偶像/K-POP/케이팝", "coaster": "遊樂園/主題樂園/雲霄飛車/花屋敷/Hanayashiki/amusement park/theme park/遊園地/놀이공원/에버랜드/愛寶樂園/Everland/樂天世界/롯데월드/Lotte World/環球影城/Universal Studios",
    "spa": "汗蒸幕/三溫暖/sauna/サウナ/찜질방/사우나", "park": "公園/공원/สวนสาธารณะ/công viên", "river": "大橋/대교", "boat": "遊船/遊湖/遊河/划船/クルーズ/cruise/boat tour/유람선/크루즈",
    "a_udon": "讚岐烏龍", "a_tonkatsu": "矢場とん", "a_takoyaki": "타코야키/타코야끼", "a_gyudon": "松屋/Matsuya",
    "a_conbini": "=全家/全家便利/全家超商/711/7-11/セブンイレブン/セブン-イレブン/ファミリーマート/ローソン/편의점/세븐일레븐/GS25/萊爾富/=小七/羅森",
    "c_raft": "桂林山水/桂林陽朔", "c_westlake": "杭州西湖", "f_burger": "麥當勞/McDonald's/マクドナルド/맥도날드/摩斯漢堡/モスバーガー/Shake Shack/hamburger",
    "f_cocktail": "酒吧", "f_bakery": "麵包/パン屋さん", "f_cake": "甜點店", "dessert": "甜點", "f_noodles": "麵線/麵屋", "pho": "Pho",
    "h_hotel": "渡假飯店/度假飯店", "mall": "高島屋/伊勢丹/三越/LaLaport/ららぽーと", "h_furniture": "宜家家居", "h_oldgate": "古城牆",
    "torii": "=신사", "aquarium": "江之島水族館", "g_castle": "Disneyland", "massage": "SPA 按摩", "onsen": "溫泉街", "h_fishmarket": "海鮮市場", "nightmarket": "觀光夜市",
}
# 只有吃的站（種類是吃的、咖啡）才算的字：漢堡也是德國的城市
KIND_EAT = {"f_burger": "漢堡/burger"}
# 不是吃的站才算的字：在香港、中國「飯店」「酒店」也可能是吃飯的地方
KIND_NOT_EAT = {"h_hotel": "飯店/酒店/旅館/旅店/inn"}

# ---------- 品牌、店名、街區和各國的一般詞（2026-12-25 補） ----------
# 三張表：ANY 哪種站都算（= 是整個站名才算）、EAT 只有吃的站才算、PLACE 吃的站不算。
# 商場、街區、景點的字放 PLACE：「LUCUA 樓上的某餐廳」不該配到百貨公司。店名會撞到一般詞、人名的放 EAT。

# 短又普通的牌子（LOFT 是閣樓、HANDS 是手、GU 太短、PARCO 是義大利文的公園）：要接在地名旁邊才算
AREAS = """銀座/新宿/澀谷/池袋/有樂町/上野/秋葉原/原宿/吉祥寺/錦糸町/調布/橫濱/梅田/難波/心齋橋/天王寺/京都/神戶/三宮/名古屋/靜岡/博多/天神/福岡/札幌/仙台/廣島/沖繩/那霸/台場/
澀谷店/新宿店/銀座店/池袋店/梅田店/難波店/心齋橋店""".replace("\n", "").split("/")


def by_area(*brands):
    return "/".join(x for b in brands for x in ["=" + b, *(a + b for a in AREAS if not a.endswith("店")), *(b + a for a in AREAS)])


# 大車站：「京都站」「京都車站」「京都駅」整個站名才算。後面接別的（京都車站的拉麵小路）就不是車站
STATIONS = """京都/大阪/新大阪/梅田/博多/小倉/札幌/新千歲/小樽/函館/旭川/仙台/名古屋/新宿/池袋/上野/品川/澀谷/秋葉原/橫濱/新橫濱/神戶/新神戶/三宮/姬路/岡山/廣島/熊本/長崎/別府/由布院/奈良/高山/富山/輕井澤/
首爾/龍山/釜山/東大邱/慶州/水原/台北/台中/高雄/台南/花蓮/台東/嘉義/新竹/宜蘭/板橋/左營/北京南/上海虹橋/杭州東/成都東/西九龍""".replace("\n", "").split("/")
STATIONS_EN = "Kyoto/Osaka/Shin-Osaka/Hakata/Sapporo/Otaru/Nagoya/Shinjuku/Ueno/Shinagawa/Yokohama/Sendai/Hiroshima/Himeji/Nara/Seoul/Busan/Taipei".split("/")

ANY = {
    # 吃的
    "ramen": """AFURI/阿夫利/博多一雙/博多一双/元祖長濱屋/元祖長浜屋/長濱屋/長浜屋/長濱拉麵/ShinShin/博多だるま/博多達摩/暖暮/銀座篝/銀座 篝/六厘舍/六厘舎/麵屋武藏/麺屋武蔵/麵屋一燈/無敵家/ラーメン二郎/幸楽苑/幸樂苑/
えびそば/一幻拉麵/油そば/まぜそば/鶏そば/煮干しそば/つけそば/來來亭/来来亭/三田製麺所/三田製麵所/らぁ麺/らあめん/らぁめん/人類みな麺類/屯京/ラー麺/札幌味噌拉麵/ラーメン横丁/Ramen Nagi""",
    "sushi": "爭鮮/根室花丸/根室花まる/はま寿司/トリトン/すしざんまい/元氣壽司/元気寿司/魚べい/かっぱ寿司/數寄屋橋次郎/すきやばし次郎/にぎり長次郎/회전초밥/おすし/お寿司",
    "a_kaisendon": "築地虎杖/つじ半/辻半/滝波食堂/瀧波食堂/きくよ食堂/海膽丼/うに丼/鮭魚卵丼/いくら丼/三色丼/黑鮪魚丼/マグロ丼/鮪丼/生魚片蓋飯/海鮮蓋飯/うにむらかみ",
    "a_gyudon": "なか卯/豚丼/燒肉丼/烤牛肉丼/ローストビーフ丼/牛肉蓋飯/佰食屋",
    "a_unagi": "宇奈とと/宇奈とゝ/Unatoto/竹葉亭/野田岩/蓬萊軒/蓬莱軒/うな重/うな丼/鰻丼/鰻屋/장어/ひつまぶし",
    "a_tonkatsu": "かつくら/Katsukura/まい泉/邁泉/銀座梅林/さぼてん 新宿/新宿さぼてん/炸牛排/牛かつ/牛カツ/Gyukatsu/京都勝牛/カツ丼/勝丼/吉豚屋/돈까스/돈카츠/吉列豬扒/炸豬扒",
    "a_tempura": "銀座天一/つな八/天吉屋/金子半之助/てんぷら/天丼てんや/天麩羅/텐동",
    "a_yakitori": "鳥貴族/Torikizoku/串かつ/串揚げ/やきとり/烤雞肉串/田中串炸/達摩串炸/串炸達摩/新世界達摩/串かつだるま/串カツだるま/だるま串かつ",
    "izakaya": "磯丸水産/磯丸水產/權八/権八/Gonpachi/塚田農場/土間土間/大眾酒場/立吞/立ち飲み/炉端焼/爐端燒/ろばた/Robatayaki/日式酒場",
    "grill": """叙々苑/敘々苑/牛角燒肉/牛繁/ジンギスカン/成吉思汗烤肉/成吉思汗烤羊肉/成吉思汗達摩/達摩成吉思汗/成吉思汗だるま/だるま成吉思汗/ジンギスカンだるま/札幌達摩/札幌だるま/すすきのだるま/達摩烤肉/達摩烤羊肉/達摩羊肉/ホルモン/やきにく/老乾杯/碳佐麻里/烤豬肉/烤腸/烤大腸/곱창/막창/고기집/고깃집/金豬食堂/금돼지식당/夢炭/몽탄/烤肋排/Smokehouse/
姜虎東白丁/강호동백정""",
    "hotpot": "肉多多/石二鍋/無老鍋/青花驕/鍋物/串串香/呷哺呷哺/小肥羊/湊湊/마라탕/MK Restaurant/MK Restaurants/MK Gold/MK Suki/=MK/重慶老火鍋",
    "a_shabu": "涮乃葉/Mo-Mo-Paradise/Mo Mo Paradise/橘色涮涮屋/涮涮屋/但馬屋/木曾路/涮羊肉/涮肉/東來順/聚寶源",
    "a_sukiyaki": "三嶋亭/三島亭壽喜燒",
    "a_kaiseki": "菊乃井/瓢亭/京都吉兆/和久傳/和久伝/京料理/懐石",
    "soup": "もつ鍋/牛腸鍋/內臟鍋/水炊き/水炊鍋/薑母鴨/羊肉爐/燒酒雞/麻油雞/牛肉湯/羊肉湯/排骨湯/牛尾湯/馬鈴薯湯/豬骨湯/醒酒湯/蛤蜊湯/泡菜鍋/大醬湯/一隻雞/土俗村/토속촌/감자탕/해장국/곰탕/닭한마리/재첩국/김치찌개/된장찌개/河東館/하동관/陳玉華/soup",
    "feast": "韓食/韓式餐廳/한식/Korean restaurant/bibimbap/비빔밥",
    "chicken": "橋村/교촌/bhc/BBQ 炸雞/BBQ Chicken/굽네/起家雞/胖老爹/頂呱呱/Popeyes/Jollibee/快樂蜂/Texas Chicken/手羽先/世界の山ちゃん/世界的山將/風來坊/炸雞啤酒/치맥/통닭",
    "cafe": """Arabica/Blue Bottle/藍瓶/Fuglen/Stumptown/Peet's/Tim Hortons/Costa Coffee/Caffè Nero/Les Deux Magots/雙叟/Tully's/タリーズ/DOUTOR/ドトール/羅多倫/Komeda/コメダ/客美多/猿田彥/猿田彦/路易莎/Louisa/85度C/Ediya/이디야/
Paul Bassett/폴바셋/할리스/Twosome Place/투썸/테라로사/Terarosa/앤트러사이트/프릳츠/瑞幸/Luckin/M Stand/Waveon/웨이브온/피아크/亞坤/Ya Kun/土司工坊/Toast Box/Kopitiam/caffè/kaffee/espresso/roastery/roasters/手沖/Café de l'Église/gallery cafe/=清澄白河/喝咖啡""",
    "beer": "精釀/beer garden/啤酒花園/啤酒工廠/啤酒博物館/ビール園/ビール工場/ビール博物館/biergarten/brauhaus/Hofbräuhaus/BrewDog/beers/호프집",
    "f_cocktail": "cocktails",
    "matcha": "伊藤久右衛門/伊藤久右衞門/丸久小山園/祇園辻利/都路里/茶寮翠泉/福壽園/福寿園/虎屋/とらや/鶴屋吉信/蕨餅/わらび餅/どら焼き/いちご大福/草莓大福/抹茶甜點/抹茶冰淇淋",
    "okonomi": "美津の/美津野/鶴橋風月/みっちゃん/お好み村/Okonomimura/もんじゃ焼き/月島もんじゃ/ねぎ焼き/=月島/鉄板焼",
    "a_takoyaki": "銀だこ/Gindaco/わなか/くくる/會津屋/会津屋/明石燒/明石焼",
    "a_omurice": "ポムの樹/たいめいけん/泰明軒/煉瓦亭/キチキチ/Kichi Kichi",
    "a_curry": "CoCo壱番屋/CoCo壹番屋/CoCo Ichibanya/壱番屋/壹番屋/ココイチ/湯咖喱/咖喱飯/카레",
    "a_udon": "丸亀製麺/丸龜製麺/つるとんたん/Tsurutontan/はなまる/麵通團/麺通団/おかきた/岡北/山元麺蔵/山元麵藏/우동/きしめん/碁子麵/棊子麵/味噌煮込/山本屋本店/山本屋總本家",
    "a_soba": "메밀/막국수/소바/更科堀井",
    "a_soda": "喫茶店/純喫茶/咖啡蘇打",
    "seafood": """蟹道樂/かに道楽/螃蟹/帝王蟹/松葉蟹/毛蟹/鱈場蟹/大閘蟹/かに本家/かに家/crab/crabs/咖哩蟹/咖哩螃蟹/咖喱蟹/醬蟹/醬油蟹/간장게장/꽃게/대게/扇貝/烤貝/貝殼燒/烤蛤蜊/조개구이/횟집/Jay Fai/Jae Fai/เจ๊ไฝ/痣姐/Laem Charoen/Savoey""",
    "b_tomyum": "泰國料理/泰式料理/泰國菜/泰式餐廳/Thai restaurant/Thai food/瓦城/P'Aor/Pe Aor/タイ料理",
    "b_chickenrice": "威南記/Wee Nam Kee",
    "b_bakkutteh": "松發/黃亞細/發起人/Ng Ah Sio",
    "b_chillicrab": "無招牌海鮮/No Signboard/長堤海鮮/Long Beach Seafood",
    "b_mangorice": "Mae Varee/Kor Panich/K Panich",
    "pho": "越南料理/越式料理/越南餐廳/越南菜/Vietnamese restaurant/ベトナム料理/베트남 음식",
    "dimsum": "551蓬萊/551蓬莱/551 HORAI/蓬萊豬肉包/豚まん/肉まん/狗不理/蓮香樓/蓮香居/陸羽茶室/美心皇宮/陶陶居/廣州酒家/港式點心/=551",
    "c_hktea": "冰廳/澳洲牛奶公司/翠華餐廳/港式茶餐廳/檀島咖啡餅店/勝香園",
    "c_beefnoodle": "九記牛腩/牛腩/老董牛肉",
    "f_noodles": """雲吞麵/雲吞面/鮮蝦雲吞/麥奀/麥文記/沾仔記/何洪記/竹昇麵/車仔麵/米線/米粉湯/譚仔/螺螄粉/酸辣粉/重慶小麵/擔擔麵/担々麺/擔仔麵/度小月/陽春麵/切仔麵/板麵/船麵/船粉/boat noodle/boat noodles/noodles/粿條/
bún/Mì Quảng/Cao Lầu/冷麵/냉면/沖繩麵/沖縄そば/ソーキそば/八重山そば/宮古そば/Wattana Panich""",
    "f_congee": "海鮮粥", "f_dumpling": "四海遊龍/八方雲集/餛飩/抄手/餃子の王将/大阪王将/大阪王將/교자/dumplings/wonton",
    "c_boba": """50嵐/春水堂/翰林茶館/CoCo都可/都可茶飲/KOI Thé/清心福全/可不可熟成紅茶/麻古茶坊/珍煮丹/迷客夏/Milksha/龜記/一沐日/鮮茶道/茶湯會/貢茶/Gong Cha/공차/老虎堂/Tiger Sugar/鹿角巷/幸福堂/日出茶太/Chatime/喜茶/HEYTEA/奈雪的茶/霸王茶姬/Chagee/
蜜雪冰城/茶顏悅色/手搖飲料/手搖杯/飲料店/奶茶/milk tea""",
    "c_saltchicken": "豪大大/香雞排",
    "f_twbreakfast": "美而美/麥味登/拉亞漢堡/早安美芝城/弘爺漢堡",
    "f_steak": "いきなり!ステーキ/Peter Luger/彼得魯格/Wolfgang's Steakhouse/Ruth's Chris/茹絲葵/ビフテキ/entrecôte/steaks",
    "f_burger": "Five Guys/In-N-Out/Fergburger/Kua Aina/Kua'Aina/Lotteria/儂特利/롯데리아/Freshness Burger/Umami Burger",
    "f_pizza": "必勝客/達美樂/Domino's/pizzas",
    "f_pasta": "義式餐廳/義大利餐廳/義大利菜/義式料理/Italian restaurant/薩莉亞/サイゼリヤ/Saizeriya/洋麺屋五右衛門/洋麵屋五右衛門/イタリアン/ristorante",
    "f_taco": "墨西哥餐廳/墨西哥料理/墨西哥菜/Mexican restaurant/taco/burritos",
    "f_paella": "西班牙餐廳/西班牙料理/西班牙菜/tapas",
    "f_hotdog": "currywurst/咖哩香腸/德國香腸/Nathan's Famous/Gray's Papaya",
    "f_curry": "Dishoom/印度菜/탄두리",
    "f_waffle": "Flipper's/フリッパーズ/Eggs 'n Things/厚鬆餅/Manneken/マネケン/ホットケーキ/waffles/pancakes",
    "f_brunch": "=Bills/Bills 銀座/Bills 表參道/Bills 七里濱/Bills 台場/Bills お台場/Bills 橫濱/Bills 大阪/Bills 福岡/Sarabeth's/Eggslut/Egg Drop/에그드랍/Isaac Toast/이삭토스트/Clinton St. Baking/Clinton Street Baking/The Breakfast Club/toast/토스트/トースト",
    "f_cake": "HARBS/ハーブス/LeTAO/ルタオ/小樽洋菓子舖/きのとや/Kinotoya/Lady M/千層蛋糕/年輪蛋糕/バウムクーヘン/起司塔/cheese tart/りくろー/Rikuro/老爺爺起司蛋糕/Cédric Grolet/Sachertorte/薩赫蛋糕/tiramisu/提拉米蘇/cakes/Henri Charpentier",
    "f_macaron": "Ladurée/拉杜麗/Pierre Hermé/macarons",
    "f_croissant": "Dominique Ansel/鹽可頌/croissants",
    "f_bakery": "Bakehouse/Du Pain et des Idées/Poilâne/Eric Kayser/Maison Kayser/吳寶春/VIRON/志津屋/進進堂/進々堂/生吐司/食パン/乃が美/bagel/bagels/貝果/ベーグル/베이글/London Bagel Museum/런던베이글뮤지엄/倫敦貝果博物館/성심당/Paris Baguette/巴黎貝甜/파리바게뜨/Tous Les Jours/뚜레쥬르/소금빵",
    "f_donut": "Krispy Kreme/Dunkin/던킨/노티드/Knotted/donuts/doughnuts",
    "f_chocolate": "白色戀人公園/白い恋人パーク/Shiroi Koibito Park/白色戀人觀光工廠/Godiva/歌帝梵/Läderach/Jacques Genin/La Maison du Chocolat/巧克力/チョコ/ショコラ/초코/Royce 巧克力/ロイズ",
    "f_crepe": "crepes/crêpes",
    "f_icecream": "Giolitti/Ben & Jerry's/Häagen-Dazs/哈根達斯/배스킨라빈스/Baskin Robbins/Blue Seal/ブルーシール/Berthillon/宮原眼科/ジェラート/젤라또/芋頭冰",
    "f_pudding": "義順牛奶公司/雙皮奶/燉奶",
    "dessert": "許留山/鮮芋仙/Meet Fresh/愛玉/芋圓/紅豆湯/冰果室/冰店/思慕昔/Smoothie House/八寶冰/설빙/Sulbing/煎蕊/cendol/halo-halo/halo halo/desserts/디저트/スイーツ",
    "f_tea": "下午茶/茶室/茶行/茶莊/天仁茗茶/紫藤廬/一保堂/Fortnum & Mason/福南梅森/TWG Tea/Mariage Frères/high tea/紅茶專賣",
    "f_fruit": "千疋屋/Sembikiya/西村フルーツパーラー/西村水果/fruit parlor",
    "f_oyster": "oyster/カキ小屋",
    "f_foodcourt": "熟食中心/小販中心/food centre/food center/Food Republic/大食代/麥士威/Maxwell Food Centre/Time Out Market/Eataly",
    "f_buffet": "饗食天堂/漢來海港/旭集/食べ飲み放題",
    "f_salad": "salads",
    # 這些不是吃的圖，可是吃的站也可能這樣寫
    "a_conbini": "Seicomart/セイコーマート/ミニストップ/Ministop/이마트24/emart24/OK Mart/=CU",
    "street": "おかげ横丁/托福橫丁/厄除橫丁/Okage Yokocho/=祇園",
    "neon": "克拉碼頭/Clarke Quay/駁船碼頭/Boat Quay/羅伯遜碼頭/Robertson Quay",
    "h_souvenir": "六花亭/牛舌餅/太陽餅/鉅記手信/鉅記餅家/咀香園/手信/赤福/名產",
    "ring": "戒指大學/반지대학", "tteok": "辣炒年糕/年糕鍋",
    # 整個站名就是它才算的地名、店名（地名後面接別的就不是它了）
    "h_vintage": "=下北澤/=高圓寺/=Shimokitazawa", "books": "=神保町/=Jimbocho",
    "h_lake": "=西湖/=West Lake/Hồ Tây/河內西湖", "onsen": "=由布院/=湯布院/=別府/=草津/=城崎/=熱海/=下呂/=鬼怒川/=定山溪/=登別",
    "beach": "=蘇美島/=Koh Samui/=沙美島/=長灘島/=Boracay/=麗貝島/=石澳/=Shek O", "stage": "=大學路/=대학로/=百老匯/=Broadway",
}

EAT = {
    "ramen": "天下一品/神座/Kamukura/花月嵐/山頭火/日高屋/風雲兒/風雲児/味仙/豬骨", "sushi": "美登利/花丸/長次郎", "a_kaisendon": "虎杖/海膽", "a_unagi": "鰻",
    "a_tonkatsu": "かつや/勝牛/Saboten/和幸", "a_tempura": "てんや", "izakaya": "笑笑/居酒", "i_gyutan": "利久/喜助/ねぎし", "i_lurou": "金峰", "i_oyster_omelet": "忠誠號", "grill": "牛角/六歌仙/安樂亭/成吉思汗/屋馬/原燒/ribs",
    "hotpot": "築間/馬辣/詹記/太和殿/鼎王/老四川", "okonomi": "千房/Chibo/風月/味乃家/八昌/長田屋", "a_takoyaki": "甲賀流/赤鬼", "a_omurice": "北極星", "a_soba": "更科/藪",
    "a_curry": "咖哩/咖喱/curry/自由軒/Bondy", "seafood": "蟹/海鮮", "f_twbreakfast": "興隆居", "f_dumpling": "扁食/王將/王将", "dimsum": "包子/茶樓", "dessert": "After You", "a_bento": "飯包", "soup": "沙鍋/砂鍋", "f_cake": "Angelina/安潔莉娜/モンブラン",
    "matcha": "大福/羊羹/銅鑼燒", "f_pizza": "比薩", "f_icecream": "蜷尾家/パフェ/parfait/聖代", "chicken": "山將", "c_boba": "可不可/得正/萬波/一點點", "f_steak": "Morton's", "beer": "pub",
    "f_chocolate": "chocolate/chocolat", "fine": "Robuchon/侯布雄/Narisawa/Florilège/Gaggan/Odette/Eleven Madison Park/Le Bernardin/Alain Ducasse",
}

PLACE = {
    "a_daruma": "達摩/daruma/だるま/ダルマ",  # 吃的站寫達摩是店名（札幌的烤羊肉、大阪的串炸），不是不倒翁
    # 買的
    "mall": f"""大丸/Daimaru/Takashimaya/Isetan/Mitsukoshi/松坂屋/Matsuzakaya/SOGO/そごう/太平洋崇光/崇光百貨/パルコ/巴而可/LUMINE/ルミネ/NEWoMan/ニュウマン/KITTE/GRAND FRONT/グランフロント/LUCUA/ルクア/LINKS UMEDA/銀座 SIX/GINZA SIX/G SIX/
東京中城/Tokyo Midtown/東京ミッドタウン/六本木之丘/六本木新城/六本木ヒルズ/Roppongi Hills/麻布台之丘/麻布台ヒルズ/Azabudai Hills/表參道之丘/表參道 Hills/表参道ヒルズ/Omotesando Hills/東急廣場/東急プラザ/Tokyu Plaza/澀谷109/Shibuya 109/澀谷 Hikarie/渋谷ヒカリエ/
丸井今井/新宿丸井/有樂町丸井/=丸井/OIOI/岩田屋/松屋銀座/銀座松屋/松屋淺草/Matsuya Ginza/阪急うめだ/JR 博多城/JR博多シティ/AMU PLAZA/アミュプラザ/MARK IS/Solaria Plaza/ソラリアプラザ/DiverCity/ダイバーシティ東京/AQUA CITY/アクアシティ/池袋太陽城/太陽城池袋/池袋陽光城/サンシャインシティ/Sunshine City/晴空街道/Solamachi/ソラマチ/
ラフォーレ原宿/Laforet Harajuku/Laforet 原宿/永旺/AEON/イオンモール/Namba Parks/なんばパークス/難波公園商場/
outlets/アウトレット/奧特萊斯/暢貨/아울렛/เอาท์เล็ท/臨空城/購物廣場/購物城/購物村/名品城/ショッピングプラザ/ショッピングセンター/쇼핑몰/쇼핑센터/mall/department stores/
La Vallée Village/Bicester Village/比斯特/The Mall Firenze/Woodbury Common/Le Bon Marché/樂蓬馬歇/Galeries Lafayette/老佛爺/Printemps Haussmann/Harrods/哈洛德/Selfridges/塞爾福里奇/Macy's/梅西百貨/Bloomingdale's/Saks Fifth Avenue/Rinascente/
新光三越/=遠百/大遠百/微風廣場/微風南山/微風信義/微風松高/微風南京/微風台北車站/京站時尚/=京站/漢神巨蛋/漢神/夢時代/義享天地/美麗華百樂園/比漾廣場/宏匯廣場/
時代廣場/K11/朗豪坊/Langham Place/太古廣場/Pacific Place/太古城中心/又一城/Festival Walk/新城市廣場/希慎廣場/Hysan Place/荷里活廣場/東薈城/Citygate Outlets/Citygate Outlet/MegaBox/圓方商場/
ION Orchard/VivoCity/怡豐城/Bugis Junction/Funan/Mandarin Gallery/新達城/Suntec City/Mustafa Centre/慕達發/The Shoppes/
Terminal 21/Central Embassy/Central Festival/CentralFestival/Central Ladprao/Central Chidlom/Central Pattaya/Central Plaza/CentralPlaza/EmQuartier/=Emporium/The Emporium/EmSphere/MBK/Siam Center/Siam Discovery/Gaysorn/=Platinum/水門 Platinum/Jungceylon/江西冷/
Vincom/Saigon Centre/Diamond Plaza/Tràng Tiền Plaza/Pavilion KL/Pavilion Kuala Lumpur/Pavilion Bukit Bintang/柏威年/Suria KLCC/Sunway Pyramid/Mid Valley/Berjaya Times Square/成功時代廣場/Mall of Asia/
樂天世界購物中心/樂天世界商場/樂天世界百貨/Lotte World Mall/롯데월드몰/Centum City/센텀시티/新世界 Centum/더현대/The Hyundai/COEX/코엑스/Starfield/스타필드/두타몰/Doota/갤러리아/IFC 商場/
萬象城/大悅城/恆隆廣場/港匯恆隆/IAPM/太古里/太古匯/Taikoo Li/=SKP/北京 SKP/{by_area("PARCO")}""",
    "shop": f"""3COINS/3 COINS/スリーコインズ/大創/DAISO/ダイソー/다이소/=Seria/=セリア/百元商店/十元商店/百円ショップ/100円ショップ/Standard Products/MINISO/名創優品/Flying Tiger/フライングタイガー/台隆手創館/手創館/東急 HANDS/東急ハンズ/Tokyu Hands/無印/
唐吉訶德/唐吉軻德/激安殿堂/驚安殿堂/驚安的殿堂/ドン・キホーテ/Don Don Donki/DONKI/MEGA Don Quijote/寶雅/小北百貨/生活百貨/優衣庫/ユニクロ/유니클로/ZARA/=H&M/=GAP/ジーユー/Primark/SPAO/스파오/MUSINSA/무신사/思夢樂/Shimamura/しまむら/ワークマン/WORKMAN/A Bathing Ape/BAPE/Louis Vuitton/
四條河原町/四条河原町/=河原町/センター街/谷中銀座/戶越銀座/戸越銀座/砂町銀座/十條銀座/地藏通/=巢鴨/阿美橫町/阿美橫丁/アメ横/Ameyoko/=銀座/=Ginza/銀座通/銀座大道/=原宿/=Harajuku/=表參道/
美國村/アメリカ村/アメ村/Amerikamura/購物/商圈/逛街/步行街/shopping/ショッピング/쇼핑/쇼핑거리/지하상가/지하쇼핑/衣料街/服飾街/
=南浦洞/=남포동/光復路/광복로/=西面/=서면/東城路/동성로/新沙洞林蔭道/가로수길/=聖水洞/=성수동/烏節路/Orchard Road/Bugis Street/武吉士街/Siam Square/暹羅廣場/暹羅商圈/Saigon Square/=銅鑼灣/利東街/王府井/三里屯/西單/春熙路/
第五大道/Fifth Avenue/5th Avenue/攝政街/Regent Street/牛津街/Oxford Street/龐德街/Bond Street/卡納比街/Carnaby Street/康多提街/康多堤大道/Via Condotti/獨立大街/Istiklal/İstiklal/Pitt Street Mall/
{by_area("LOFT", "ロフト", "HANDS", "ハンズ", "GU")}""",
    # 有拱頂的老商店街。谷中銀座、戶越銀座是露天的，留在上面
    "i_arcade": "天神橋筋/筋商店街/狸小路/Tanukikoji/新京極/寺町京極/戎橋筋/三宮センター街/三宮中心街/アーケード街/=本通/廣島本通/本通り商店街/平和通",
    "h_drug": """松本清/松本清藥妝/マツキヨ/Matsumoto Kiyoshi/大國藥妝/ダイコクドラッグ/SUGI/スギ薬局/COCOKARA/ココカラファイン/Tomod's/トモズ/Sundrug/サンドラッグ/ツルハ/鶴羽/Welcia/ウエルシア/唐吉訶德藥妝/唐吉訶德買藥妝/康是美/Cosmed/Mannings/萬寧藥妝/
Citypharma/Pharmacie/farmacia/Apotheke/Walgreens/CVS Pharmacy/Duane Reade/Guardian 藥妝""",
    "h_makeup": "=cosme/cosme TOKYO/cosme OSAKA/cosme store/莎莎國際/卓悅/ETUDE/innisfree/悅詩風吟/Chicor/시코르/Sulwhasoo/雪花秀/資生堂/Ulta Beauty",
    "h_super": """Costco/好市多/コストコ/코스트코/成城石井/KALDI/カルディ/カルディコーヒーファーム/KALDI COFFEE FARM/咖樂迪咖啡農場/Big C/BigC/Lotus's/Tesco/樂天瑪特/Lotte Mart/E-Mart/易買得/하나로마트/家樂福/Carrefour/카르푸/全聯福利中心/=全聯/PX Mart/大潤發/RT-Mart/=愛買/美廉社/スーパー玉出/
MaxValu/マックスバリュ/ロピア/LOPIA/サンエー/Gourmet Market/Tops Market/Villa Market/Rimping/FairPrice/Cold Storage/昇菘/Sheng Siong/city'super/ParknShop/=百佳/=Wellcome/Wellcome 惠康/Whole Foods/Trader Joe's/Walmart/沃爾瑪/Aldi/Lidl/Sainsbury's/Waitrose/Monoprix/Franprix/Mercadona/Woolworths/山姆會員店/supermarkets""",
    "h_toy": """寶可夢中心/宝可梦中心/Pokémon Center/ポケモンセンター/포켓몬센터/任天堂/Nintendo TOKYO/Nintendo OSAKA/Nintendo KYOTO/Nintendo Store/ニンテンドー/JUMP SHOP/ジャンプショップ/三麗鷗專賣店/三麗鷗商店/Sanrio Store/橡子共和國/どんぐり共和国/Donguri Republic/吉卜力商店/KIDDY LAND/キデイランド/博品館/
LEGO Store/樂高專賣店/樂高商店/樂高旗艦店/Hamleys/FAO Schwarz/迪士尼商店/迪士尼專賣店/ディズニーストア/Disney Store/LINE FRIENDS/Kakao Friends/카카오프렌즈/公仔店/模型專賣/海賊王草帽商店/麥わらストア""",
    "a_gacha": "轉蛋/ガチャガチャ/ガシャポン/가챠/C-pla", "a_claw": "Taito Station/タイトーステーション/GiGO/ゲームセンター/電玩中心/遊戲中心/인형뽑기",
    "i_electronics": "日本橋電器街/日本橋電電城/日本橋電電街/電電城/電電街/電器街/電気街/でんでんタウン/Den Den Town/Denden Town",
    "h_stationery": "伊東屋/Itoya/世界堂/鳩居堂/Traveler's Factory/トラベラーズファクトリー/金玉堂/ARTBOX/아트박스",
    "h_furniture": "NITORI/宜得利/Francfranc/フランフラン/特力和樂/=HOLA/家飾店",
    "h_sneaker": "ABC-MART/ABCマート/에이비씨마트/Onitsuka Tiger/鬼塚虎/オニツカタイガー/New Balance/Foot Locker/JD Sports/Nike Store/=Nike/Nike 原宿/Nike 旗艦店/Niketown/adidas/Converse/=atmos/波鞋街/鞋店",
    "books": "TSUTAYA/紀伊國屋/紀伊国屋/Kinokuniya/淳久堂/ジュンク堂/丸善/MARUZEN/BOOKOFF/ブックオフ/三省堂/Waterstones/Foyles/Barnes & Noble/Strand Bookstore/Daunt Books/books/교보문고/教保文庫/영풍문고/金石堂/古書街/古書店/책방/漫畫店",
    "h_vinyl": "Tower Records/Disk Union/ディスクユニオン/淘兒唱片/HMV Record", "kpop": "Ktown4u/Withmuu/Music Korea/KWANGYA/K-Star Road",
    "g_perfume": "diptyque/Le Labo/Jo Malone/Tamburins/탬버린즈",
    "h_souvenir": "道の駅/道之驛/roadside station/伴手/土產店/souvenirs", "h_dutyfree": "免稅購物/T Galleria/DFS/King Power/王權免稅",
    "h_flea": "鴨寮街/摩羅上街/二手市場/古物市場/flea markets/vide-grenier/古董街", "h_flowermarket": "花墟", "g_bird": "雀鳥花園",
    # 市場、夜市、街
    "market": "朝市/早市/morning market/mercado/mercato/markthalle/marché des/marché aux/marché d'Aligre/bazaar/souk/巴扎/集市/pasar/恰圖恰/洽圖洽/Chatuchak/札都甲/卸売市場/farmers market/markets",
    "nightmarket": "女人街/Ladies Market/Ladies' Market/Asiatique/Sunday Walking Street/Saturday Walking Street/週日步行街/週六步行街/基隆廟口/廟口夜市/night markets",
    "neon": "歌舞伎町/Kabukicho/薄野/すすきの/Susukino/蘭桂坊/Lan Kwai Fong/北新地/國分町/国分町/弘大/홍대/Hongdae/=旺角/=Mong Kok/芭達雅步行街/Pattaya Walking Street/Walking Street Pattaya/夜生活",
    "street": "古い町並/町並み/古街/宿場町/馬籠宿/妻籠宿/奈良井宿/祇園散步/おはらい町/老街區",
    # 看的
    "museum": """紀念館/記念館/資料館/文學館/文学館/展覽館/展示館/陳列館/藝廊/畫廊/gallery/museums/musée/museo/museu/museen/kunsthalle/kunsthaus/pinacoteca/pinakothek/Galleria Borghese/Galleria degli/Galleria Nazionale/ギャラリー/갤러리/기념관/전시관/หอศิลป์/藝術館/美術センター/
當代藝術館/teamLab/チームラボ/MoMA/Guggenheim/古根漢/Tate Modern/Tate Britain/泰特現代/龐畢度/Pompidou/奧賽/Musée d'Orsay/烏菲茲/Uffizi/Fondation Louis Vuitton/路易威登基金會/故居/人權館""",
    "g_science": "科技館/科學技術館/科学技術館/科學工藝博物館/科工館/科學未來館/科学未来館/日本未來館/Miraikan/科學中心",
    "aquarium": "池袋太陽城水族館/太陽城水族館/陽光水族館/サンシャイン水族館/Sunshine Aquarium/樂天世界水族館/Lotte World Aquarium/롯데월드 아쿠아리움/海生館/海洋生物博物館/海洋生物館/Aqua Park/アクアパーク/マリンワールド/Marine World/シーワールド/SeaWorld/Sea World/海響館/átoa/アトア/oceanarium/aquariums/水族公園",
    "zoo": "サファリパーク/사파리/zoologischer garten/tierpark/zoológico/野生動物公園/動物王國", "e_sheep": "羊群牧場/양떼목장/綿羊牧場",
    "g_greenhouse": "花卉溫室/botanical gardens/botanic gardens/植物公園",
    "coaster": """長島溫泉樂園/長島樂園/ナガシマスパーランド/Nagashima Spa Land/讀賣樂園/よみうりランド/Yomiuriland/枚方公園/ひらかたパーク/LEGOLAND/樂高樂園/レゴランド/레고랜드/六福村/劍湖山世界/麗寶樂園/遊樂世界/遊樂場/兒童新樂園/Dream World/Dreamworld/
Six Flags/Knott's Berry Farm/康尼島/Coney Island/東京巨蛋城/東京ドームシティ/Tokyo Dome City/超級任天堂世界/Super Nintendo World/amusement parks/theme parks""",
    "g_castle": "三麗鷗彩虹樂園/Sanrio Puroland/サンリオピューロランド", "g_cinema": "影城/片廠/cinemas/cineplex/シネマ/CGV/메가박스/롯데시네마/IMAX/Studio Tour/BIFF 廣場/BIFF Square",
    "stage": "歌舞伎座/Kabukiza/能樂堂/亂打秀/난타/太陽劇團/Cirque du Soleil/音樂廳/演藝廳/表演廳/concert hall/콘서트홀/百老匯秀/百老匯劇/Broadway Show/戲劇院/theaters",
    "g_concert": "小巨蛋/高雄巨蛋/Zepp/KSPO Dome", "g_iceskate": "溜冰店/滑冰店", "g_bowling": "Round1/ラウンドワン",
    "g_baseball": "神宮球場/Jingu Stadium/東京ドーム/Tokyo Dome/京セラドーム/Kyocera Dome/福岡ドーム/PayPay Dome/PayPayドーム/バンテリンドーム/札幌ドーム/ES CON Field/エスコンフィールド/橫濱球場/横浜スタジアム/馬自達球場/マツダスタジアム/Yankee Stadium/洋基球場/Dodger Stadium/道奇球場/Oracle Park/Citi Field",
    "g_soccer": "Stamford Bridge/Emirates Stadium/Wembley Stadium/溫布利球場/football club",
    "torii": """神宮/天滿宮/天神社/Jingu/Tenmangu/Hachimangu/Taisha/諏訪大社/熊野本宮大社/熊野那智大社/松尾大社/日吉大社/多賀大社/宗像大社/三嶋大社/富士山本宮淺間大社/上野東照宮/芝東照宮/久能山東照宮/明神社/不動神社/天満神社""",
    "pagoda": """東本願寺/西本願寺/建仁寺/東福寺/天龍寺/大德寺/仁和寺/高台寺/知恩院/增上寺/妙心寺/相國寺/三千院/寂光院/石山寺/三井寺/延曆寺/延暦寺/高野山/金剛峯寺/室生寺/藥師寺/唐招提寺/元興寺/鎌倉長谷寺/奈良長谷寺/建長寺/中尊寺/毛越寺/立石寺/永平寺/瑞巖寺/
成田山/新勝寺/川崎大師/池上本門寺/豪德寺/深大寺/高幡不動/不動尊/喜多院/須磨寺/圓教寺/善通寺/多寶塔/多宝塔/Higashi Hongan-ji/Nishi Hongan-ji/Higashi Honganji/Nishi Honganji/Ninna-ji/Ninnaji/Tofuku-ji/Tofukuji/Kennin-ji/Kenninji/Tenryu-ji/Tenryuji/Daitoku-ji/Daitokuji/Kodai-ji/Kodaiji/Chion-in/Zojo-ji/Zojoji/日本寺廟""",
    "a_momiji": "楓葉/楓紅/紅葉狩り/香嵐溪/香嵐渓/永觀堂/永観堂/Eikando/단풍/autumn foliage",
    "jcastle": "岡崎城/岐阜城/備中松山城/小田原城/會津若松城/会津若松城/鶴之城/鶴ヶ城/上田城/小倉城/島原城/唐津城/中津城/伊賀上野城/和歌山城/福山城/岡山城/丸岡城/越前大野城/清洲城/掛川城/濱松城/Odawara Castle/Gifu Castle/Okayama Castle/Kokura Castle/Wakayama Castle/Japanese castle",
    "wat": "wat/วัดพระ/วัดใหญ่/金佛寺/大理石寺/雲石寺/水門寺/วัดไตรมิตร/泰國寺廟", "c_temple": "天后廟/觀音廟/關聖帝君廟/王爺廟/祖師廟/土地公廟/三太子廟/文武廟/車公廟/慈祐宮/奉天宮/朝天宮/代天府/福德宮/宮廟/Tin Hau Temple/Man Mo Temple",
    "cathedral": "明洞聖堂/명동성당/明洞教堂/明洞大教堂/Myeongdong Cathedral", "d_castle": "城堡",
    "mosque": "camii/ジャーミイ", "palace": "慶熙宮/경희궁/華城行宮/화성행궁",
    "deck": """展望室/展望所/展望塔/展望ロビー/觀景塔/觀景平台/觀景樓/高空觀景台/瞭望塔/전망타워/전망공원/observation tower/observation deck/Sky100/天際100/Tokyo City View/東京シティビュー/六本木之丘展望台/六本木新城展望台/SUMMIT One Vanderbilt/One World Observatory/Edge NYC""",
    "b_rainbowstairs": "Batu Caves", "b_cave": "鍾乳洞/鐘乳洞/洞窟/洞穴/cave/caves/동굴/秋芳洞",
    "park": """杜樂麗花園/Tuileries/盧森堡花園/Jardin du Luxembourg/御苑/Gyoen/神宮外苑/六義園/後樂園庭園/小石川後樂園/岡山後樂園/濱離宮/浜離宮/清澄庭園/舊古河庭園/Hyde Park/Regent's Park/Ueno Park/Yoyogi Park/Maruyama Park/Inokashira Park/Nakajima Park/Odori Park/Lumphini Park/Lumpini Park/
Parco Sempione/Parco degli/Parco del/Parco della/Parco nazionale/綠地公園/親水公園""",
    "flower": "花卉公園/花之公園/フラワーパーク/Flower Park/玫瑰園/薔薇園/バラ園/rose garden/牡丹園/鬱金香花海/四季彩之丘/四季彩の丘/ネモフィラ/粉蝶花/波斯菊/コスモス畑/賞花/플라워가든/日立海濱公園/国営ひたち海浜公園/Hitachi Seaside Park",
    "mountain": "步道/古道/登山/健行/爬山/百岳/trail/trails/trailhead/hike/trekking/트레킹/둘레길/올레길/Olle Trail/遊步道/遊歩道",
    "ski": "ski/滑雪度假村/スキー/스키/GALA 湯澤/GALA湯沢/Gala Yuzawa/苗場/八方尾根/栂池高原/白馬五龍/留壽都/Rusutsu/ルスツ/安比高原/志賀高原/富良野滑雪/富良野スキー/용평/비발디파크/Vivaldi Park",
    "a_ryokan": "大丸別莊/大丸別荘", "a_kimono": "きもの/和裝體驗/和装/京都夢館/=夢館/着物レンタル", "a_hanabi": "花火/firework/불꽃놀이",
    "onsen": "層雲峽溫泉/湯畑/日歸溫泉/日帰り入浴/公眾浴場/大眾浴池/公衆浴場/足湯/極樂湯/極楽湯/hot spring/hot springs/thermal baths/thermal bath/노천탕/Spa World/スパワールド/世界大溫泉",
    "spa": "SPA LAND/스파랜드", "massage": "spa/推拿/足療/足浴/指壓",
    "h_lake": """摩周湖/屈斜路湖/然別湖/朱鞠內湖/豬苗代湖/猪苗代湖/諏訪湖/濱名湖/浜名湖/三方五湖/宍道湖/奧多摩湖/天池/賽里木湖/納木錯/羊卓雍錯/日內瓦湖/琉森湖/盧塞恩湖/圖恩湖/布里恩茲湖/國王湖/科莫湖/加爾達湖/布萊德湖/太浩湖/蒂卡波湖/普卡基湖/瓦納卡湖/瓦卡蒂波湖/
lake/lakes/lago di/lago de/lac d'/lac de/lac Léman/호수/湖邊散步""",
    "h_canyon": "層雲峽/層雲峡/昇仙峽/昇仙峡/三段峽/天龍峽/惠那峽", "h_stream": "猊鼻溪/嚴美溪/抱返溪谷/溪邊",
    "h_cliff": "岬/好望角/Cape of Good Hope/懸崖步道/sea cliffs", "h_forest": "森林遊樂區/forests", "waterfall": "falls/waterfalls/大瀑布", "beach": "海邊/해변/playa/plage/beaches/海濱沙灘/ชายหาด",
    "g_snorkel": "青之洞窟/青の洞窟/藍洞/Blue Cave", "c_raft": "陸龍灣/陸龍湾/Tam Coc/Tràng An/長安生態/寧平遊船/三谷碧洞",
    "river": "盤浦漢江公園/반포한강공원/蠶院漢江公園/잠원한강공원/纛島漢江公園/뚝섬한강공원/望遠漢江公園/망원한강공원/蘭芝漢江公園/난지한강공원/二村漢江公園/이촌한강공원/蠶室漢江公園/잠실한강공원/清溪川/청계천/Cheonggyecheon", "harbour": "尖沙咀海濱/尖沙咀星光大道/Avenue of Stars/幻彩詠香江/Symphony of Lights/中環碼頭",
    "boat": "遊覽船/遊覧船/觀光船/観光船/海賊船/川下り/屋形船/乘船遊覽/遊船票/boat trip/boat cruise/sailing/yacht/帆船體驗", "h_ferry": "高速船/水上巴士/water bus/海上巴士/乘船處/乗船場/搭船/客輪/jetty/ferries",
    "snow": "かやぶきの里/茅葺之里/茅草屋之里/美山合掌", "h_campus": "大學/고려대/연세대", "h_graffiti": "壁畫村/彩繪街/street murals", "h_library": "libraries",
    # 坐的
    "h_train": "登山電車/登山鐵道/登山鉄道/高鐵/鉄道駅/列車/" + "/".join([f"={c}{s}" for c in STATIONS for s in ("站", "車站", "駅")] + [f"={c} Station" for c in STATIONS_EN] + ["=서울역", "=부산역", "=용산역"]),
    "h_airport": "搭飛機/登機/班機/航班/起飛/飛機起降/=羽田/=成田/=仁川/=Haneda/=Narita/air terminal", "h_bus": "巴士轉運/公車轉運/客運轉運/搭巴士/夜行バス",
}

# 台灣各地會寫的站名（2026-12-25）。這裡都是用種類圖，有自己那張的寫在 MORE
TAIWAN = {
    "street": "迪化街/剝皮寮/神農街/武家屋敷/老街屋", "neon": "=西門町/西門町商圈/西門町逛街/西門町徒步區/西門商圈", "c_temple": "關渡宮/指南宮/鎮瀾宮/三鳳宮/南鯤鯓/武廟/天公廟/大天后宮",
    "pavilion": "林本源園邸/板橋林家花園", "h_lake": "水庫/=慈湖/鯉魚潭/澄清湖/梅花湖/內湖大湖", "beach": "白沙灣/白砂灣/沙崙海灘/福隆海邊",
    "h_station": "勝興車站/集集車站/集集火車站/菁桐車站/車埕車站/追分車站/北門驛/打狗驛/合興車站",
    "i_skywalk": "岡山之眼", "h_oldgate": "恆春古城/恆春東門/恆春南門/恆春西門/左營舊城/鳳儀門", "h_forest": "綠色隧道/忘憂森林", "h_graffiti": "彩虹眷村/彩繪村", "nightmarket": "墾丁大街", "h_ferry": "旗津渡輪/鼓山渡輪",
    "h_cloudsea": "阿里山日出/阿里山看日出/祝山日出/祝山觀日", "museum": "故宮南院/故宮博物院南部院區", "h_souvenir": "貢糖/牛軋糖", "park": "草悟道", "h_subway": "美麗島站", "snow": "=美山町", "f_foodcourt": "回民街",
}


def _more(table, extra):
    """補進上面的表。= 開頭的只有 MORE_KIND 看得懂，都放那裡"""
    for kind, text in extra.items():
        for w in dict.fromkeys(w.strip() for w in text.replace("\n", "/").split("/")):
            if w:
                t = MORE_KIND if w[0] == "=" else table
                t[kind] = "/".join(x for x in (t.get(kind), w) if x)


_more(MORE_KIND, ANY)
_more(KIND_EAT, EAT)
_more(KIND_NOT_EAT, PLACE)
_more(KIND_NOT_EAT, TAIWAN)

# 吃的喝的那些種類。站的種類是吃的、名字又寫了吃什麼，就用吃的圖，不用旁邊那個地標的（例：道頓堀的一蘭）
FOOD = """
a_udon a_soba a_tempura a_tonkatsu a_unagi a_kaisendon a_takoyaki a_yakitori a_gyudon a_curry a_omurice a_sukiyaki a_shabu a_kaiseki
a_bento a_onigiri a_dango a_taiyaki a_kakigori a_sake a_soda b_tomyum b_somtam b_mangorice b_thaitea b_chickenrice b_springroll b_phin
b_bakkutteh b_laksa b_satay b_chillicrab c_duck c_xlb c_pullnoodle c_lamb c_mapo c_jianbing c_gaiwan c_hktea c_bolo c_eggtart c_siumei
c_boba c_beefnoodle c_saltchicken d_pretzel d_fondue sushi ramen izakaya matcha okonomi padthai pho banhmi hotpot dimsum dessert seafood
tteok soup grill feast chicken fine cafe beer
i_lurou i_oyster_omelet i_stinkytofu i_douhua i_misua i_guabao i_pineapplecake i_teishoku i_hamburg i_gyutan
""".split()

# 遮掉的詞：跟它重疊、又沒把它整個包進去的比對字不算（「大阪城市」不是大阪城，「第一蘭園」不是一蘭）
MASK = """
城市/果園區/浪花市/櫻花市/雪花市/棉花市/第一/竹林寺/竹林院/便宜/中國油/上午/大石庭園/昭和室
松本清張/大創新/大創意/大創作/大創業/唐吉訶德雕像/唐吉訶德銅像/唐吉訶德風車/神宮前/神宮寺/神宮丸太町/古道具/登山用品/岬町/和田岬/岬の分教場/岬之分教場/豆花魚/豆花飯/豆花牛肉
漢堡排/漢堡肉/焼きそば/焼そば/やきそば/辣炒雞排/炒雞排/닭갈비/大學芋/大学芋/大學眼科/大學路/大學士/高鐵塔/復古道/歡喜茶/女神宮/海神宮/福山城區/上田城區/Chocolate Ville/National Mall/The Mall/Pall Mall/Salt Lake/Lake Street/Lake Shore Drive
Church Street/Church Road/Church's/Falls Church/Cathedral Cove/Cathedral Rock/Cathedral Valley/教堂岩/教堂灣/教堂街/光之教堂/水之教堂/風之教堂/光の教会/水の教会/Church of the Light/Church on the Water/石之教堂/高原教堂/紙教堂/鹽教堂/水晶教堂/高跟鞋教堂/婚紗教堂
天空步道/空中步道/海濱步道/海岸步道/海上步道/濱海步道/水岸步道/親水步道/河濱步道/木棧步道/環湖步道/湖濱步道/湖畔步道/玻璃步道/人行步道/櫻花步道
沙浴場/砂浴場
"""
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
