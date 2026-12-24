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
    ("漁人碼頭", None, SF, "l42_05"), ("漁人碼頭", None, TAIPEI, "h_ferry"),
    ("松島", None, SENDAI, "l23_01"), ("松島", None, BUSAN, None), ("松島海上纜車", None, BUSAN, "l04_07"),
    ("環球影城", None, OSAKA, "l03_04"), ("環球影城", None, KYOTO, "l03_04"), ("環球影城", None, LA, "l03_04"), ("環球影城", None, BEIJING, "coaster"),
    ("日本橋", None, DANANG, "l18_04"), ("日本橋", None, TOKYO, None), ("龍山寺", None, NHATRANG, "l47_04"), ("龍山寺", None, TAIPEI, "c_temple"),
    ("故宮", None, BEIJING, "c_redgate"), ("故宮博物院", None, TAIPEI, "museum"), ("和平紀念公園", None, TAIPEI, "h_monument"),
    ("粉紅教堂", None, DANANG, "l18_05"), ("中華街", None, KOBE, None),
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
    ("一蘭 道頓堀店", "eat", OSAKA, "ramen"), ("道頓堀 蟹道樂", "eat", OSAKA, "l03_02"),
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
    ("慢慢來民宿", None, OKINAWA, "h_guesthouse"), ("山田桑的家", None, KYOTO, None), ("藍瓶咖啡", "cafe", TOKYO, "cafe"), ("% Arabica 京都嵐山", "cafe", KYOTO, None),
    ("貓咪咖啡廳", None, SEOUL, "g_catcafe"), ("鼎泰豐", "eat", TAIPEI, "dimsum"), ("敘敘苑燒肉", "eat", TOKYO, "grill"), ("築地市場吃壽司", "eat", TOKYO, "sushi"),
    ("淺草寺", None, TOKYO, "l01_03"), ("淺草", None, TOKYO, "l01_03"), ("晴空塔", None, TOKYO, "l01_02"), ("Tokyo Skytree", None, TOKYO, "l01_02"),
    ("東京タワー", None, TOKYO, "lattice"), ("澀谷十字路口", None, TOKYO, "a_crossing"), ("明治神宮", None, TOKYO, "l01_05"), ("阿美橫町", None, TOKYO, None),
    ("上野動物園", None, TOKYO, "zoo"), ("新宿御苑賞櫻", None, TOKYO, "sakura"), ("河口湖溫泉旅館", None, TOKYO, "a_ryokan"), ("迪士尼海洋", None, TOKYO, "l01_08"),
    ("唐吉訶德買藥妝", None, OSAKA, "h_drug"), ("黑門市場", "eat", OSAKA, "l03_09"), ("道頓堀跑跑人", None, OSAKA, "l03_02"), ("大阪城公園", None, OSAKA, "l03_01"),
    ("USJ", None, OSAKA, "l03_04"), ("伏見稻荷 千本鳥居", None, KYOTO, "l10_02"), ("奈良餵鹿", None, KYOTO, "deer"), ("和服體驗", None, KYOTO, "a_kimono"),
    ("二条城", None, KYOTO, None), ("有馬溫泉 金の湯", None, OSAKA, "l24_06"), ("神戶牛排 莫利亞", "eat", KOBE, "f_steak"), ("美麗海水族館", None, OKINAWA, "l02_02"),
    ("國際通逛街", None, OKINAWA, "l02_06"), ("租車 OTS", None, OKINAWA, "h_car"), ("小樽運河", None, HOKKAIDO, "canal"), ("富良野薰衣草", None, HOKKAIDO, "a_lavender"),
    ("湯咖哩 GARAKU", "eat", HOKKAIDO, "a_curry"), ("兼六園", None, KANAZAWA, None), ("金澤21世紀美術館", None, KANAZAWA, "museum"), ("合掌村", None, NAGOYA, "snow"),
    ("海雲臺", None, BUSAN, "seaside"), ("甘川文化村", None, BUSAN, "hillhouse"), ("豬肉湯飯", "eat", BUSAN, "soup"), ("景福宮", None, SEOUL, "palace"),
    ("廣藏市場 綠豆煎餅", "eat", SEOUL, "market"), ("올리브영", None, SEOUL, "h_drug"), ("太平山頂", None, HONGKONG, "c_peak"), ("蘭芳園", "eat", HONGKONG, "c_hktea"),
    ("維多利亞港", None, HONGKONG, "harbour"), ("水門市場", None, BANGKOK, "market"), ("Wat Arun", None, BANGKOK, "prang"), ("Jodd Fairs", None, BANGKOK, "nightmarket"),
    ("泰式按摩", None, BANGKOK, "massage"), ("巴拿山佛手橋", None, DANANG, "handbridge"), ("美溪沙灘", None, DANANG, "beach"), ("魚尾獅", None, SINGAPORE, "b_merlion"),
    ("艾菲爾鐵塔", None, PARIS, "d_eiffel"), ("Louvre Museum", None, PARIS, "d_louvre"), ("聖母院", None, PARIS, "l53_04"), ("外灘", None, SHANGHAI, "l11_01"),
    ("新江之島水族館", None, TOKYO, "aquarium"), ("時代廣場", None, NEWYORK, None), ("Shake Shack", "eat", NEWYORK, "f_burger"), ("成田機場", None, TOKYO, "h_airport"), ("Hotel Gracery", None, TOKYO, "h_hotel"),
]

CASES = TRAPS + NAMES
