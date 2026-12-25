# 挑圖的測試題（手寫的部分）：(站名或 [中文, 當地文字…], 種類, 這趟的城市, 要配到的圖)。圖是 None 代表不配，牌面放種類圖示。
# export_app.py 會先用 Python 跑一遍，再寫進 RadishCoreTests/scene-cases.json 給 Swift 跑同一份。
TOKYO, OSAKA, KYOTO = ("東京", "JP", 35.68, 139.76), ("大阪市", "JP", 34.69, 135.50), ("京都", "JP", 35.01, 135.77)
SENDAI, NAGOYA, OKINAWA = ("仙台", "JP", 38.27, 140.87), ("名古屋", "JP", 35.18, 136.91), ("沖繩", "JP", 26.34, 127.80)
HOKKAIDO, KANAZAWA, KOBE = ("北海道", "JP", 43.06, 141.35), ("金澤", "JP", 36.56, 136.66), ("神戶", "JP", 34.69, 135.20)
SEOUL, BUSAN, HONGKONG = ("首爾", "KR", 37.57, 126.98), ("釜山", "KR", 35.16, 129.06), ("香港", "HK", 22.30, 114.17)
TAIPEI, NEWYORK, LA = ("台北", "TW", 25.03, 121.56), ("紐約", "US", 40.71, -74.01), ("洛杉磯", "US", 34.05, -118.24)
SF, BEIJING, SHANGHAI = ("舊金山", "US", 37.77, -122.42), ("北京", "CN", 39.90, 116.40), ("上海", "CN", 31.23, 121.47)
BANGKOK, DANANG, NHATRANG = ("曼谷", "TH", 13.75, 100.50), ("峴港", "VN", 16.05, 108.21), ("芽莊", "VN", 12.24, 109.19)
SINGAPORE, PARIS, LONDON = ("新加坡", "SG", 1.35, 103.82), ("巴黎", "FR", 48.86, 2.35), ("倫敦", "GB", 51.51, -0.13)
HAMBURG, DUBAI, HAWAII = ("漢堡", "DE", 53.55, 9.99), ("杜拜", "AE", 25.20, 55.27), ("夏威夷", "US", 19.70, -155.09)

TRAPS = [
    # 別的城市有同名的
    ("中央公園", None, NEWYORK, "l38_05"), ("中央公園", None, SENDAI, "park"), ("Central Park", None, LONDON, None),
    ("漁人碼頭", None, SF, "l42_05"), ("漁人碼頭", None, TAIPEI, "l58_10"),
    ("松島", None, SENDAI, "l23_01"), ("松島", None, BUSAN, None), ("松島海上纜車", None, BUSAN, "l04_07"),
    ("環球影城", None, OSAKA, "l03_04"), ("環球影城", None, KYOTO, "l03_04"), ("環球影城", None, LA, "l03_04"), ("環球影城", None, BEIJING, "coaster"),
    ("日本橋", None, DANANG, "l18_04"), ("日本橋", None, TOKYO, None), ("龍山寺", None, NHATRANG, "l47_04"), ("龍山寺", None, TAIPEI, "c_temple"),
    ("故宮", None, BEIJING, "c_redgate"), ("故宮博物院", None, TAIPEI, "l58_06"), ("和平紀念公園", None, TAIPEI, "h_monument"),
    ("粉紅教堂", None, DANANG, "l18_05"), ("中華街", None, KOBE, "i_chinatown"),
    # 隔壁城市、遠一點但只有一個的
    ("東大寺", None, OSAKA, "l26_02"), ("奈良公園", None, OSAKA, "deer"), ("金閣寺", None, OSAKA, "a_kinkaku"), ("清水寺", None, TOKYO, "l10_01"),
    ("大英博物館", None, PARIS, "museum"), ("白金漢宮", None, PARIS, "l54_04"),
    # 地標比種類先
    ("迪士尼", None, TOKYO, "l01_08"), ("迪士尼樂園", None, HONGKONG, "l07_04"), ("迪士尼", None, PARIS, "g_castle"), ("迪士尼音樂廳", None, LA, "l41_04"),
    ("銀閣寺", None, KYOTO, "l10_07"), ("金閣寺", None, KYOTO, "a_kinkaku"), ("天壇大佛", None, HONGKONG, "l07_03"), ("天壇", None, BEIJING, "c_altar"),
    ("藍色清真寺", None, DUBAI, "mosque"), ("邦代海灘", None, ("雪梨", "AU", -33.87, 151.21), "l50_03"),
    # 旁邊的旅館、車站、分店，不是地標；更長的字先
    ("環球影城飯店", None, OSAKA, "h_hotel"), ("清水寺旁的民宿", None, KYOTO, "h_guesthouse"), ("帆船飯店", None, DUBAI, "e_sailhotel"),
    ("東京車站", None, TOKYO, "l01_06"), ("通天閣店", None, OSAKA, None), ("巴拿山纜車", None, DANANG, "cable"), ("大阪城市導覽", None, OSAKA, None),
    ("一蘭 道頓堀店", "eat", OSAKA, "ramen"), ("道頓堀 蟹道樂", "eat", OSAKA, "seafood"),
    # 英文要整個字，重音符號不能省出別的意思
    ("Hawaii Volcanoes", None, HAWAII, "e_lava"), ("Volcanoes Lookout", None, HAWAII, None), ("Canoe rental", None, HAWAII, "g_kayak"),
    ("Phố cổ", None, DANANG, None), ("Phở 10", None, DANANG, "pho"), ("Chao Phraya", None, BANGKOK, None),
    # 只有「漢堡」
    ("漢堡", "eat", TOKYO, "f_burger"), ("漢堡", None, HAMBURG, None), ("漢堡市政廳", "sight", HAMBURG, None),
    # 短的字切到別的詞
    ("淺草花屋敷", None, TOKYO, "coaster"), ("花屋", None, TOKYO, "h_flowermarket"), ("小田家", None, KYOTO, None), ("小田家民宿", None, KYOTO, "h_guesthouse"),
    ("第一蘭園", None, OSAKA, None), ("上午門票先買", None, BEIJING, None), ("便宜家庭小館", None, TOKYO, None), ("신사동", None, SEOUL, None),
    ("中國油畫院", None, BEIJING, None),
]

# 台灣人自己會打的站名
NAMES = [
    ("一蘭拉麵", "eat", TOKYO, "ramen"), ("全家", None, TOKYO, "a_conbini"), ("7-11", None, TOKYO, "a_conbini"), ("7-ELEVEN 淺草店", None, TOKYO, "a_conbini"),
    ("慢慢來民宿", None, OKINAWA, "h_guesthouse"), ("山田桑的家", None, KYOTO, None), ("藍瓶咖啡", "cafe", TOKYO, "cafe"), ("% Arabica 京都嵐山", "cafe", KYOTO, "cafe"),
    ("貓咪咖啡廳", None, SEOUL, "g_catcafe"), ("鼎泰豐", "eat", TAIPEI, "dimsum"), ("敘敘苑燒肉", "eat", TOKYO, "grill"), ("築地市場吃壽司", "eat", TOKYO, "sushi"),
    ("淺草寺", None, TOKYO, "l01_03"), ("淺草", None, TOKYO, "l01_03"), ("晴空塔", None, TOKYO, "l01_02"), ("Tokyo Skytree", None, TOKYO, "l01_02"),
    ("東京タワー", None, TOKYO, "lattice"), ("澀谷十字路口", None, TOKYO, "a_crossing"), ("明治神宮", None, TOKYO, "l01_05"), ("阿美橫町", None, TOKYO, "shop"),
    ("上野動物園", None, TOKYO, "zoo"), ("新宿御苑賞櫻", None, TOKYO, "sakura"), ("河口湖溫泉旅館", None, TOKYO, "a_ryokan"), ("迪士尼海洋", None, TOKYO, "l01_08"),
    ("唐吉訶德買藥妝", None, OSAKA, "h_drug"), ("黑門市場", "eat", OSAKA, "l03_09"), ("道頓堀跑跑人", None, OSAKA, "l03_02"), ("大阪城公園", None, OSAKA, "l03_01"),
    ("USJ", None, OSAKA, "l03_04"), ("伏見稻荷 千本鳥居", None, KYOTO, "l10_02"), ("奈良餵鹿", None, KYOTO, "deer"), ("和服體驗", None, KYOTO, "a_kimono"),
    ("二条城", None, KYOTO, None), ("有馬溫泉 金の湯", None, OSAKA, "l24_06"), ("神戶牛排 莫利亞", "eat", KOBE, "f_steak"), ("美麗海水族館", None, OKINAWA, "l02_02"),
    ("國際通逛街", None, OKINAWA, "l02_06"), ("租車 OTS", None, OKINAWA, "h_car"), ("小樽運河", None, HOKKAIDO, "canal"), ("富良野薰衣草", None, HOKKAIDO, "a_lavender"),
    ("湯咖哩 GARAKU", "eat", HOKKAIDO, "a_curry"), ("兼六園", None, KANAZAWA, "l70_01"), ("金澤21世紀美術館", None, KANAZAWA, "museum"), ("合掌村", None, NAGOYA, "snow"),
    ("海雲臺", None, BUSAN, "seaside"), ("甘川文化村", None, BUSAN, "hillhouse"), ("豬肉湯飯", "eat", BUSAN, "soup"), ("景福宮", None, SEOUL, "palace"),
    ("廣藏市場 綠豆煎餅", "eat", SEOUL, "s_gwangjang"), ("올리브영", None, SEOUL, "h_drug"), ("太平山頂", None, HONGKONG, "c_peak"), ("蘭芳園", "eat", HONGKONG, "c_hktea"),
    ("維多利亞港", None, HONGKONG, "harbour"), ("水門市場", None, BANGKOK, "market"), ("Wat Arun", None, BANGKOK, "prang"), ("Jodd Fairs", None, BANGKOK, "nightmarket"),
    ("泰式按摩", None, BANGKOK, "massage"), ("巴拿山佛手橋", None, DANANG, "handbridge"), ("美溪沙灘", None, DANANG, "beach"), ("魚尾獅", None, SINGAPORE, "b_merlion"),
    ("艾菲爾鐵塔", None, PARIS, "d_eiffel"), ("Louvre Museum", None, PARIS, "d_louvre"), ("聖母院", None, PARIS, "l53_04"), ("外灘", None, SHANGHAI, "l11_01"),
    ("新江之島水族館", None, TOKYO, "aquarium"), ("時代廣場", None, NEWYORK, "l38_04"), ("Shake Shack", "eat", NEWYORK, "f_burger"), ("成田機場", None, TOKYO, "h_airport"), ("Hotel Gracery", None, TOKYO, "h_hotel"),
]

# 2026-12-25 補字：連鎖店、餐廳、一般詞。答案是先想好再跑的
ROME, HANOI, NAGASAKI = ("羅馬", "IT", 41.90, 12.50), ("河內", "VN", 21.03, 105.85), ("長崎", "JP", 32.75, 129.87)
KAOHSIUNG, FUKUOKA, BOSTON = ("高雄", "TW", 22.63, 120.30), ("福岡", "JP", 33.59, 130.40), ("波士頓", "US", 42.36, -71.06)
MILAN, VIENNA, WASHINGTON = ("米蘭", "IT", 45.46, 9.19), ("維也納", "AT", 48.21, 16.37), ("華盛頓", "US", 38.91, -77.04)


def each(want, cat, city, names):
    return [(n, cat, city, want) for n in names.split("/")]


CHAINS = [
    *each("h_drug", "shop", TOKYO, "松本清 新宿三丁目店/SUGI 藥局/ツルハドラッグ/COCOKARA FINE"), *each("h_drug", None, PARIS, "Citypharma/Pharmacie Monge"), *each("h_drug", "shop", TAIPEI, "康是美/屈臣氏"),
    *each("mall", "shop", OSAKA, "大丸梅田店/高島屋/LUCUA 1100/阪急うめだ本店/臨空城 Premium Outlets"), *each("mall", "shop", TOKYO, "LUMINE EST/澀谷 PARCO/PARCO 澀谷/GINZA SIX/KITTE 丸之內/表參道 Hills"),
    *each("mall", "shop", BANGKOK, "Terminal 21/EmQuartier/MBK Center"), *each("mall", "shop", HONGKONG, "時代廣場/K11 Art Mall/又一城"), *each("mall", "shop", KAOHSIUNG, "漢神巨蛋/夢時代/新光三越 左營店"),
    *each("s_hyundai", "shop", SEOUL, "더현대 서울"), *each("mall", "shop", SEOUL, "Starfield Hanam/더현대 판교"), *each("books", "shop", TAIPEI, "誠品生活松菸/紀伊國屋書店 微風店"),
    *each("h_super", "shop", TOKYO, "成城石井/KALDI COFFEE FARM/Costco 幕張"), *each("h_super", "shop", BANGKOK, "Big C 拉差丹利店/Tops Market"), *each("h_super", "shop", TAIPEI, "家樂福桂林店/全聯福利中心"),
    *each("shop", "shop", TOKYO, "3COINS 原宿本店/澀谷 LOFT/LOFT 池袋/東急 HANDS/HANDS 新宿店/GU 銀座店/GU/大創/無印良品 銀座/MEGA 唐吉訶德 澀谷本店/ドン・キホーテ 新宿"),
    *each("h_stationery", "shop", TOKYO, "銀座伊東屋/世界堂 新宿本店"), *each("h_toy", "shop", TOKYO, "寶可夢中心 池袋/Pokémon Center Shibuya/任天堂旗艦店/JUMP SHOP/迪士尼商店"),
    *each("a_gacha", "shop", TOKYO, "轉蛋專賣店/ガシャポンのデパート"), *each("h_sneaker", "shop", OSAKA, "ABC-MART 心齋橋/Onitsuka Tiger"), *each("h_makeup", "shop", TOKYO, "@cosme TOKYO/ETUDE HOUSE"),
    *each("h_furniture", "shop", TOKYO, "NITORI 新宿/Francfranc 青山"), *each("i_electronics", "shop", TOKYO, "Bic Camera 有樂町/Yodobashi Akiba/友都八喜/山田電機"),
]

EATS = [
    *each("ramen", "eat", TOKYO, "AFURI 惠比壽/銀座 篝/六厘舍/麵屋武藏 新宿本店"), *each("ramen", "eat", FUKUOKA, "博多一雙/元祖長浜屋/博多だるま"), *each("sushi", "eat", HOKKAIDO, "根室花丸/トリトン 円山店"),
    *each("a_kaisendon", "eat", TOKYO, "築地虎杖 魚河岸千兩/つじ半"), *each("a_unagi", "eat", NAGOYA, "熱田蓬萊軒/鰻 木屋"), *each("a_tonkatsu", "eat", KYOTO, "名代かつくら/京都勝牛/牛カツ 元村"),
    *each("a_tempura", "eat", TOKYO, "金子半之助/つな八"), *each("a_yakitori", "eat", OSAKA, "鳥貴族/達摩串炸/串かつ 田中"), *each("izakaya", "eat", TOKYO, "磯丸水產/權八 西麻布"),
    *each("i_gyutan", "eat", SENDAI, "利久牛舌/牛たん炭焼 利久/喜助"), *each("grill", "eat", HOKKAIDO, "達摩成吉思汗烤肉/松尾ジンギスカン"), *each("grill", "eat", TOKYO, "叙々苑/牛角"),
    *each("soup", "eat", FUKUOKA, "もつ鍋 やま中/博多水炊き とり田"), *each("soup", "eat", BUSAN, "元祖蛤蜊湯/감자탕"), *each("a_kaiseki", "eat", KYOTO, "菊乃井 本店/瓢亭"),
    *each("matcha", "eat", KYOTO, "伊藤久右衛門 本店/茶寮都路里"), *each("okonomi", "eat", OSAKA, "千房 道頓堀店/美津の"), *each("seafood", "eat", OSAKA, "蟹道樂 本店/かに道楽"), *each("seafood", "eat", BANGKOK, "Jay Fai/建興酒家"),
    *each("a_udon", "eat", KYOTO, "おかきた/山元麺蔵"), *each("a_omurice", "eat", OSAKA, "北極星 心齋橋本店/ポムの樹"), *each("a_curry", "eat", TOKYO, "CoCo壱番屋/咖哩專賣店 Bondy"), *each("a_takoyaki", "eat", OSAKA, "わなか/甲賀流"),
    *each("cafe", "cafe", TOKYO, "Fuglen/猿田彥/Komeda"), *each("cafe", "cafe", SINGAPORE, "亞坤/Toast Box"), *each("f_waffle", "cafe", TOKYO, "Flipper's/Eggs 'n Things"), *each("f_brunch", "cafe", TOKYO, "bills 表參道/Sarabeth's"),
    *each("f_cake", "cafe", TOKYO, "HARBS/Lady M"), *each("f_cake", "cafe", PARIS, "Angelina/Cédric Grolet"), *each("f_macaron", "cafe", PARIS, "Ladurée/Pierre Hermé"), *each("f_bakery", "cafe", HONGKONG, "Bakehouse/Paris Baguette"),
    *each("f_bakery", "eat", NEWYORK, "Ess-a-Bagel/Russ Bagels"), *each("f_chocolate", None, HOKKAIDO, "白色戀人公園/ロイズ"), *each("dessert", "cafe", BANGKOK, "After You/After You Siam Paragon"),
    *each("dimsum", "eat", HONGKONG, "蓮香樓/陸羽茶室"), *each("dimsum", "eat", OSAKA, "551 蓬萊/551蓬莱 本店"), *each("c_hktea", "eat", HONGKONG, "澳洲牛奶公司/華嫂冰室"), *each("c_beefnoodle", "eat", HONGKONG, "九記牛腩/華姐清湯腩牛腩麵"),
    *each("f_noodles", "eat", HONGKONG, "麥奀雲吞麵/沾仔記"), *each("i_misua", "eat", TAIPEI, "阿宗麵線/蚵仔麵線"), *each("f_noodles", "eat", TAIPEI, "度小月"), *each("c_boba", "eat", TAIPEI, "春水堂/50嵐/迷客夏"), *each("f_twbreakfast", "eat", TAIPEI, "永和豆漿大王/阜杭豆漿"),
    *each("nightmarket", None, TAIPEI, "饒河夜市/寧夏夜市"), *each("hotpot", "eat", TAIPEI, "太和殿/詹記/築間幸福鍋物"), *each("a_shabu", "eat", BEIJING, "東來順/聚寶源涮肉"), *each("b_tomyum", "eat", TAIPEI, "瓦城/泰式料理"),
    *each("b_bakkutteh", "eat", SINGAPORE, "松發/黃亞細"), *each("pho", "eat", TAIPEI, "越南料理/越式料理 金鳳"), *each("f_taco", "eat", LA, "墨西哥餐廳/Taco Stand"), *each("chicken", "eat", SEOUL, "橋村/BBQ Chicken"),
]

SIGHTS = [
    *each("i_arcade", None, OSAKA, "天神橋筋/千林商店街/戎橋筋/心齋橋/心齋橋筋"), *each("shop", None, OSAKA, "美國村"), *each("i_arcade", None, HOKKAIDO, "狸小路"), *each("shop", None, HOKKAIDO, "三番街逛街"), *each("shop", None, TOKYO, "谷中銀座/戶越銀座商店街/原宿/銀座"), *each("shop", None, SINGAPORE, "烏節路/Orchard Road"),
    *each("shop", None, NEWYORK, "第五大道"), *each("shop", None, LONDON, "攝政街/Oxford Street"), *each("shop", None, BUSAN, "南浦洞/西面地下街"),
    *each("torii", None, KYOTO, "平安神宮/北野天滿宮/松尾大社"), *each("pagoda", None, KYOTO, "東福寺/仁和寺/天龍寺"), *each("a_momiji", None, KYOTO, "永觀堂"), *each("jcastle", None, NAGOYA, "岡崎城/岐阜城"),
    *each("wat", None, BANGKOK, "金佛寺/Wat Saket"), *each("c_temple", None, HONGKONG, "車公廟/銅鑼灣天后廟"), *each("cathedral", None, SEOUL, "明洞聖堂/명동성당"), *each("l78_05", None, VIENNA, "聖史蒂芬大教堂/Stephansdom"), *each("i_church", None, VIENNA, "Votive Church/聖伯多祿教堂"),
    *each("mosque", None, TOKYO, "東京ジャーミイ/Tokyo Camii"), *each("d_castle", None, LONDON, "溫莎城堡/利茲城堡"), *each("deck", None, TOKYO, "六本木之丘展望台/文京市民中心展望室"), *each("deck", None, HONGKONG, "天際100"),
    *each("museum", None, TOKYO, "teamLab Planets/江戶東京建物紀念館/漱石資料館"), *each("museum", None, NEWYORK, "MoMA/Guggenheim"), *each("museum", None, LONDON, "National Gallery/Tate Modern"),
    *each("g_science", None, TOKYO, "日本科學未來館/Miraikan"), *each("market", None, HOKKAIDO, "函館朝市/小樽早市"), *each("market", None, MILAN, "Mercato Comunale/Mercato Centrale"), *each("nightmarket", None, HONGKONG, "女人街/Ladies Market"),
    *each("neon", None, SINGAPORE, "克拉碼頭/Clarke Quay"), *each("neon", None, TOKYO, "歌舞伎町/新宿歌舞伎町一番街"), *each("l10_13", None, KYOTO, "鴨川/鴨川散步"), *each("h_vintage", None, TOKYO, "下北澤/高圓寺"), *each("cafe", None, TOKYO, "清澄白河"),
    *each("h_lake", None, HANOI, "西湖/Hồ Tây"), *each("h_lake", None, HOKKAIDO, "摩周湖/屈斜路湖"), *each("c_raft", None, HANOI, "陸龍灣/Tam Coc"), *each("h_cliff", None, HOKKAIDO, "宗谷岬/神威岬"),
    *each("mountain", None, TAIPEI, "七星山步道/草嶺古道/加里山登山"), *each("l74_03", None, TOKYO, "草津湯畑/草津溫泉"), *each("onsen", None, TOKYO, "熱海"), *each("ski", None, TOKYO, "GALA 湯澤/苗場"), *each("aquarium", None, KAOHSIUNG, "屏東海生館/國立海洋生物博物館"),
    *each("h_train", None, KYOTO, "京都站/京都車站/京都駅/Kyoto Station/高鐵左營站"), *each("h_ferry", None, HONGKONG, "南丫島渡輪/高速船乘船處"), *each("beach", None, BANGKOK, "蘇美島/Koh Samui"), *each("beach", None, HONGKONG, "石澳"),
    *each("park", None, PARIS, "杜樂麗花園/Jardin du Luxembourg"), *each("park", None, MILAN, "Parco Sempione"), *each("flower", None, TOKYO, "足利花卉公園/日立海濱公園"), *each("l90_04", None, NEWYORK, "Niagara Falls"), *each("waterfall", None, NEWYORK, "Kaaterskill Falls"),
    *each("coaster", None, NAGOYA, "長島溫泉樂園/LEGOLAND Japan"), *each("g_baseball", None, TOKYO, "神宮球場/東京ドーム"), *each("l53_05", None, PARIS, "蒙馬特/蒙馬特高地"), *each("l03_03", None, OSAKA, "新世界"), *each("l03_04", None, OSAKA, "超級任天堂世界/大阪影城"),
]

# 新字最容易配錯的地方
NEW_TRAPS = [
    # 短英文、普通的詞
    *each(None, None, NEWYORK, "Loft Apartment Brooklyn/Holding Hands/Artist Loft/Big City Tour/Curry Hill/Before Sunset"), *each(None, "eat", TOKYO, "Gustav 食堂/Bill's Place Kitchen"), *each("i_teishoku", "eat", TOKYO, "やよい軒/大戶屋"),
    *each("h_guesthouse", None, NEWYORK, "The Loft Hostel"), *each("h_hotel", None, HONGKONG, "Langham Place Hotel/K11 Hotel"), *each(None, None, LONDON, "The Mall/Pall Mall/Church Street"), *each(None, None, WASHINGTON, "National Mall"),
    *each("park", None, ROME, "Parco degli Acquedotti"), *each(None, None, ROME, "Parco Savello"), *each(None, None, BOSTON, "Handsome Dan's/Salt Lake City"),
    # 中文切到別的詞
    ("松本清張紀念館", None, FUKUOKA, "museum"), ("大創新園區", None, TAIPEI, None), ("大創意展", None, TAIPEI, None), ("神宮前", None, TOKYO, None), ("神宮前交差點", None, TOKYO, None), ("古道具屋", None, KYOTO, None), ("大丸別莊", None, FUKUOKA, "a_ryokan"),
    ("牛舌餅", None, TAIPEI, "h_souvenir"), ("漢堡排專賣", "eat", TOKYO, "i_hamburg"), ("挽肉と米 漢堡排", "eat", TOKYO, "i_hamburg"), ("春川辣炒雞排", "eat", SEOUL, None), ("焼きそば専門店", "eat", TOKYO, None), ("えびそば一幻", "eat", HOKKAIDO, "ramen"), ("沖縄そば", "eat", OKINAWA, "f_noodles"),
    ("炸牛排", "eat", TOKYO, "a_tonkatsu"), ("宮原眼科", "cafe", TAIPEI, "f_icecream"), ("成吉思汗陵", None, BEIJING, None), ("比薩", None, ROME, None), ("比薩", "eat", ROME, "f_pizza"), ("北極星", None, TOKYO, None), ("虎杖", None, KYOTO, None),
    ("任天堂博物館", None, KYOTO, "museum"), ("大學芋專賣", None, TOKYO, None), ("戒指大學", None, SEOUL, "ring"),
    # 蓋得很特別的教堂，磚紅雙塔那張不像
    ("光之教堂", None, OSAKA, None), ("水之教堂", None, HOKKAIDO, None), ("Cathedral Cove", None, ("奧克蘭", "NZ", -36.85, 174.76), None), ("西貢聖母院大教堂", None, ("胡志明市", "VN", 10.78, 106.70), "cathedral"),
    # 步道不是都在山上
    ("海濱步道", None, OKINAWA, None), ("親水步道", None, TAIPEI, None), ("玻璃步道", None, BEIJING, "i_skywalk"),
    # 店裡的餐廳、別的意思
    ("LUCUA 樓上晚餐", "eat", OSAKA, None), ("狸小路 晚餐", "eat", HOKKAIDO, None), ("高島屋的鼎泰豐", "eat", SINGAPORE, "dimsum"), ("松屋銀座", "shop", TOKYO, "mall"), ("松屋", "eat", TOKYO, "a_gyudon"),
    ("伊勢 托福橫丁", None, NAGOYA, "street"), ("東薈城 Citygate Outlets", "shop", HONGKONG, "mall"), ("이마트24", None, SEOUL, "a_conbini"), ("이마트", None, SEOUL, "h_super"), ("倫敦貝果博物館", "cafe", SEOUL, "f_bakery"),
    ("台北小巨蛋", None, TAIPEI, "g_concert"), ("富良野滑雪", None, HOKKAIDO, "ski"), ("青之洞窟", None, OKINAWA, "g_snorkel"), ("箱根登山電車", None, ("箱根", "JP", 35.23, 139.02), "h_train"), ("京都車站的拉麵小路", None, KYOTO, "ramen"), ("Kyoto Station Hotel", None, KYOTO, "h_hotel"),
    ("永和民宿", None, TAIPEI, "h_guesthouse"), ("金魚民宿", None, TAIPEI, "h_guesthouse"), ("築夢館", None, TAIPEI, None), ("最高鐵塔", None, TOKYO, None), ("大學士山", None, TAIPEI, None), ("溜冰店", None, TOKYO, "g_iceskate"),
    ("永遠百年老店", None, TAIPEI, None), ("歡喜茶屋", None, TAIPEI, None), ("Chocolate Ville", None, BANGKOK, None), ("Wellcome Collection", None, LONDON, None), ("San Cosme", None, ROME, None), ("鍋燒意麵", "eat", TAIPEI, None),
    ("神宮外苑銀杏", None, TOKYO, "park"), ("海鮮粥", "eat", TOKYO, "f_congee"), ("層雲峽溫泉", None, HOKKAIDO, "onsen"), ("Café de l'Église", None, PARIS, "cafe"), ("PARCO 劇場", None, TOKYO, "stage"), ("台北車站地下街", None, TAIPEI, "shop"),
    ("西湖", None, ("杭州", "CN", 30.27, 120.16), "c_westlake"), ("美國村", None, OKINAWA, "l02_05"), ("唐吉訶德雕像", None, ("馬德里", "ES", 40.42, -3.70), None), ("惠比壽花園廣場", None, TOKYO, "l01_15"),
]

# 2026-12-25 第二批：台灣、日本其他縣、歐美紐澳的新地標，和只有當地才算的同名地方
TAICHUNG, HSINCHU, TAINAN, HUALIEN = ("台中", "TW", 24.15, 120.67), ("新竹", "TW", 24.80, 120.97), ("台南", "TW", 22.99, 120.20), ("花蓮", "TW", 23.98, 121.61)
CHIAYI, KENTING, XIAN, GUILIN = ("嘉義", "TW", 23.48, 120.45), ("墾丁", "TW", 21.95, 120.80), ("西安", "CN", 34.34, 108.94), ("桂林", "CN", 25.27, 110.29)
MATSUYAMA, GIFU, KAGOSHIMA, NIKKO = ("松山", "JP", 33.84, 132.77), ("岐阜", "JP", 35.42, 136.76), ("鹿兒島", "JP", 31.60, 130.56), ("日光", "JP", 36.75, 139.60)
BARCELONA, MADRID, FLORENCE, BUDAPEST = ("巴塞隆納", "ES", 41.39, 2.17), ("馬德里", "ES", 40.42, -3.70), ("佛羅倫斯", "IT", 43.77, 11.26), ("布達佩斯", "HU", 47.50, 19.04)
REYKJAVIK, TORONTO, AUCKLAND, DELHI = ("雷克雅維克", "IS", 64.15, -21.94), ("多倫多", "CA", 43.65, -79.38), ("奧克蘭", "NZ", -36.85, 174.76), ("德里", "IN", 28.61, 77.21)
CAIRO, MUMBAI, ISTANBUL, AMSTERDAM = ("開羅", "EG", 30.04, 31.24), ("孟買", "IN", 19.08, 72.88), ("伊斯坦堡", "TR", 41.01, 28.97), ("阿姆斯特丹", "NL", 52.37, 4.90)

ROUND_TWO = [
    # 同名的地方，看這趟在哪
    ("故宮", None, TAIPEI, "l58_06"), ("故宮", None, TOKYO, None), ("故宮南院", None, CHIAYI, "museum"), ("華山", None, TAIPEI, "l58_08"), ("華山", None, XIAN, "l91_04"), ("華山", None, TOKYO, None), ("華山文創園區", None, TAICHUNG, "l58_08"),
    ("松山文創園區", None, TAIPEI, "h_factory"), ("松山機場", None, TAIPEI, "h_airport"), ("松山城", None, MATSUYAMA, "l75_02"), ("備中松山城", None, ("岡山", "JP", 34.66, 133.93), "jcastle"), ("新城老街", None, HUALIEN, "street"), ("新城", None, HUALIEN, None), ("板橋車站", None, TAIPEI, "h_train"),
    ("板橋林家花園", None, TAIPEI, "pavilion"), ("岡山之眼", None, KAOHSIUNG, "i_skywalk"), ("岡山", None, KAOHSIUNG, None), ("美濃", None, KAOHSIUNG, "l68_07"), ("美濃", None, GIFU, None), ("美濃和紙", None, GIFU, None),
    ("象山", None, TAIPEI, "l58_03"), ("象山步道", None, TAIPEI, "l58_03"), ("象山", None, GUILIN, "l94_01"), ("貓空", None, TAIPEI, "l58_15"), ("愛河", None, KAOHSIUNG, "l68_08"), ("龍山寺", None, KAOHSIUNG, "c_temple"), ("夫子廟", None, TAINAN, None), ("台南孔廟", None, TAINAN, None),
    ("青青草原", None, HSINCHU, None), ("清水", None, TAICHUNG, None), ("新竹漁人碼頭", None, HSINCHU, "h_ferry"), ("古坑綠色隧道", None, CHIAYI, "h_forest"), ("四草綠色隧道", None, TAINAN, "l67_05"), ("恆春古城", None, KENTING, "h_oldgate"), ("墾丁大街", None, KENTING, "nightmarket"),
    ("東門城", None, HSINCHU, "l63_03"), ("東門站", None, TAIPEI, None), ("阿里山日出", None, CHIAYI, "h_cloudsea"), ("阿里山", None, CHIAYI, "l66_02"), ("台中國家歌劇院", None, TAICHUNG, "l64_02"), ("國家歌劇院", None, VIENNA, "d_opera"), ("風獅爺", None, OKINAWA, "a_shisa"),
    ("櫻島", None, KAGOSHIMA, "l72_01"), ("櫻島", None, OSAKA, None), ("鴨川", None, TOKYO, None), ("上野東照宮", None, TOKYO, "torii"), ("日光東照宮", None, TOKYO, "l74_01"), ("東照宮", None, NIKKO, "l74_01"), ("草津", None, KYOTO, "onsen"), ("川越", None, OSAKA, None), ("川越", None, TOKYO, "l01_16"), ("川越冰川神社", None, TOKYO, "torii"),
    ("小印度", None, SINGAPORE, "l15_10"), ("Little India", None, LONDON, None), ("大館", None, HONGKONG, "l07_11"), ("大館", None, TOKYO, None), ("SoHo", None, NEWYORK, "l38_11"), ("Soho", None, LONDON, None), ("天空塔", None, AUCKLAND, "l89_04"), ("天空塔", None, OSAKA, None),
    ("藍湖", None, REYKJAVIK, "l84_03"), ("Blue Lagoon", None, REYKJAVIK, "l84_03"), ("藍湖", None, HOKKAIDO, None), ("黑沙灘", None, REYKJAVIK, "l84_05"), ("黑沙灘", None, HONGKONG, "beach"), ("印度門", None, DELHI, "l97_01"), ("印度門", None, MUMBAI, None),
    ("聖史蒂芬大教堂", None, BUDAPEST, "i_church"), ("鏈橋", None, BUDAPEST, "l82_03"), ("老橋", None, FLORENCE, "l79_03"), ("聖索菲亞教堂", None, ISTANBUL, "l51_02"), ("國家博物館", None, AMSTERDAM, "l81_04"), ("國家博物館", None, SEOUL, "museum"), ("西班牙廣場", None, MADRID, None),
    ("Alhambra", None, LA, None), ("諾坎普球場", None, BARCELONA, "l77_05"), ("CN Tower", None, TORONTO, "l90_05"), ("人面獅身像", None, CAIRO, "l95_01"), ("鐘樓", None, XIAN, "l91_03"), ("鐘樓", None, LONDON, "h_clocksquare"), ("十二使徒岩", None, ("墨爾本", "AU", -37.81, 144.96), "l88_01"),
    # 街區的名字只有整個站名是它才算，後面接店名的照店配
    ("LOFT 心齋橋", "shop", OSAKA, "shop"), ("優衣庫 南京東路", "shop", SHANGHAI, "shop"), ("代官山", None, TOKYO, "l01_13"),
    # 砂浴那張別的城市也能用；浴場不是
    ("別府海濱砂浴", None, FUKUOKA, "l72_03"), ("白沙浴場", None, KAOHSIUNG, None),
    # 各種小吃和體驗
    *each("i_lurou", "eat", TAIPEI, "金峰/鬍鬚張/黃記魯肉飯"), *each("i_oyster_omelet", "eat", TAIPEI, "忠誠號/賴雞蛋蚵仔煎"), *each("i_stinkytofu", "eat", TAIPEI, "深坑臭豆腐"), *each("i_douhua", "eat", TAIPEI, "豆花莊/安平豆花"), *each("i_guabao", "eat", TAIPEI, "藍家割包"),
    *each("i_pineapplecake", "shop", TAIPEI, "微熱山丘/佳德鳳梨酥"), *each("i_bungee", None, HONGKONG, "高空彈跳"), *each("i_paraglide", None, TAIPEI, "飛行傘體驗"), *each("i_rafting", None, HUALIEN, "秀姑巒溪泛舟"), ("金峰", None, HONGKONG, None), ("海蘊豆花魚", "eat", SHANGHAI, None),
    ("水晶教堂", None, TAINAN, None), ("聖家堂", None, BARCELONA, "d_sagrada"),
]

YILAN, JEJU = ("宜蘭", "TW", 24.75, 121.75), ("濟州", "KR", 33.50, 126.53)

SEOUL_OWN = [
    # 首爾單一地點的專屬圖：在首爾配得到
    *each("s_changdeok", None, SEOUL, "昌德宮/昌德宮後苑/창덕궁/Changdeokgung Palace"), *each("s_bukchon", None, SEOUL, "北村韓屋村/北村韓屋/Bukchon"), *each("s_ikseon", None, SEOUL, "益善洞/益善洞韓屋街"),
    *each("s_tongin", None, SEOUL, "通仁市場"), *each("s_gwangjang", None, SEOUL, "廣藏市場/廣藏市場生拌牛肉/광장시장"), *each("s_namdaemun", None, SEOUL, "南大門市場"), ("南大門", None, SEOUL, "fort"), *each("s_mangwon", None, SEOUL, "望遠市場/망원시장"),
    *each("s_myeongdong", None, SEOUL, "明洞/明洞逛街"), ("明洞聖堂", None, SEOUL, "cathedral"), *each("s_hongdae", None, SEOUL, "弘大/弘大商圈"), *each("s_seongsu", None, SEOUL, "聖水洞/성수동/聖水洞逛街"),
    *each("s_dongdaemun", None, SEOUL, "東大門商場/東大門批發"), ("東大門設計廣場", None, SEOUL, "ddp"), *each("s_nmk", None, SEOUL, "國立中央博物館/中央博物館/국립중앙박물관"), *each("s_warmemorial", None, SEOUL, "戰爭紀念館"),
    *each("s_mmca", None, SEOUL, "國立現代美術館/國立現代美術館 首爾館/MMCA Seoul"), *each("s_seoulforest", None, SEOUL, "首爾林/서울숲"), *each("s_seokchon", None, SEOUL, "石村湖"), *each("s_cheonggye", None, SEOUL, "清溪川"),
    *each("s_nami", None, SEOUL, "南怡島/Nami Island"), *each("s_yeouido", None, SEOUL, "汝矣島漢江公園/漢江公園/63大樓"), *each("s_cruise", None, SEOUL, "漢江遊船"), *each("s_everland", None, SEOUL, "愛寶樂園"),
    ("樂天世界", None, SEOUL, "s_lotteworld"), ("樂天世界塔", None, SEOUL, "sky"), ("樂天世界購物中心", "shop", SEOUL, "mall"), ("樂天世界水族館", None, SEOUL, "aquarium"),
    # 長得不一樣的別館、別段河岸、街區裡的店，不拿那張頂
    ("國立現代美術館 果川館", None, SEOUL, "museum"), ("盤浦漢江公園", None, SEOUL, "river"), ("聖水洞 Dior", None, SEOUL, None), ("聖水洞 藍瓶咖啡", "cafe", SEOUL, "cafe"), ("明洞餃子", "eat", SEOUL, "f_dumpling"), ("奉恩寺", None, SEOUL, None),
    # 別的城市照種類配，不配首爾那張
    ("中央博物館", None, TAIPEI, "museum"), ("國立中央博物館", None, BUSAN, "museum"), ("戰爭紀念館", None, TOKYO, "museum"), ("昌德宮", None, BUSAN, "palace"), ("樂天世界", None, BUSAN, "coaster"), ("清溪川", None, BUSAN, "river"),
    ("中央公園", None, SEOUL, "park"), ("石村湖", None, TAIPEI, None), ("首爾林", None, JEJU, None), ("明洞", None, TAIPEI, None), ("綠豆煎餅", "eat", TAIPEI, None), ("現代美術館", None, SEOUL, "museum"),
]

FIXES = [
    # 台灣新畫的三張
    *each("l58_16", None, TAIPEI, "陽明山/擎天崗/陽明山國家公園/Yangmingshan"), ("陽明山", None, SHANGHAI, None), ("陽明山溫泉飯店", None, TAIPEI, "h_hotel"),
    *each("l67_06", None, TAINAN, "七股鹽山/台南鹽山"), ("七股潟湖", None, TAINAN, None),
    *each("l64_06", None, TAICHUNG, "東海大學路思義教堂/路思義教堂/東海教堂/Luce Chapel"), ("東海大學", None, TAICHUNG, "h_campus"), ("玉山神學院教堂", None, TAICHUNG, "i_church"),
    # 達摩是店名還是不倒翁
    *each("grill", None, HOKKAIDO, "成吉思汗達摩/札幌達摩 本店/ジンギスカン だるま"), ("成吉思汗達摩", "eat", HOKKAIDO, "grill"), *each("a_yakitori", None, OSAKA, "達摩串炸/串炸達摩/串かつだるま"), ("達摩 道頓堀店", "eat", OSAKA, None),
    ("達摩", "eat", OSAKA, None), ("高崎達摩", None, TOKYO, "a_daruma"), ("達摩不倒翁彩繪", None, TOKYO, "a_daruma"), ("博多達摩", "eat", FUKUOKA, "ramen"),
    # 同名的別的地方
    ("萬神殿", None, PARIS, None), ("碧潭", None, TAIPEI, "h_ropebridge"), ("碧潭風景區", None, TAIPEI, "h_ropebridge"), ("碧潭", None, SHANGHAI, None),
    ("太平山", None, YILAN, "h_forest"), ("太平山", None, TAIPEI, "h_forest"), ("太平山", None, HONGKONG, "c_peak"), ("太平山", None, SINGAPORE, None), ("太平老街", None, CHIAYI, "street"),
    ("固力果看板", None, OSAKA, "l03_02"), ("格力高看板", None, OSAKA, "l03_02"), ("固力果看板", None, TOKYO, None),
    ("池袋太陽城", None, TOKYO, "mall"), ("サンシャインシティ", None, TOKYO, "mall"), ("池袋太陽城水族館", None, TOKYO, "aquarium"), ("太陽城", None, TOKYO, None), ("陽光城", None, SHANGHAI, None),
    ("棧貳庫", None, KAOHSIUNG, "l68_06"), ("棧貳庫", None, OSAKA, None), ("日本橋電器街", None, OSAKA, "i_electronics"), ("でんでんタウン", None, OSAKA, "i_electronics"), ("秋葉原電器街", None, TOKYO, "i_electronics"), ("日本橋", None, OSAKA, None),
]

CASES = TRAPS + NAMES + CHAINS + EATS + SIGHTS + NEW_TRAPS + ROUND_TWO + SEOUL_OWN + FIXES
