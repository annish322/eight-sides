// Photo credits, from Wikimedia Commons
const CREDITS = [
    {
        "slug":  "rodriguez",
        "by":  "Alexander Gustafsson",
        "lic":  "CC0",
        "licurl":  "http://creativecommons.org/publicdomain/zero/1.0/deed.en",
        "page":  "https://commons.wikimedia.org/wiki/File:Carrera_con_Yair_%22Pantera%22_Rodr%C3%ADguez_-i---i-_(30657689682)_cropped.jpg"
    },
    {
        "slug":  "strickland",
        "by":  "MMAnytt",
        "lic":  "CC BY-SA 4.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Sean_Strickland_at_UFN_200.png"
    },
    {
        "slug":  "imavov",
        "by":  "JoeKhanMMA",
        "lic":  "CC BY-SA 4.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Nassourdine_Imavov.jpg"
    },
    {
        "slug":  "prochazka",
        "by":  "JP#BJP",
        "lic":  "CC0",
        "licurl":  "http://creativecommons.org/publicdomain/zero/1.0/deed.en",
        "page":  "https://commons.wikimedia.org/wiki/File:Ji%C5%99%C3%AD_%22Denisa%22_Proch%C3%A1zka_2020_07_Strahov_Praha.jpg"
    },
    {
        "slug":  "saint-denis",
        "by":  "Gowdu59",
        "lic":  "CC0",
        "licurl":  "http://creativecommons.org/publicdomain/zero/1.0/deed.en",
        "page":  "https://commons.wikimedia.org/wiki/File:Benoit_Saint_Denis_Sept-2024.jpg"
    },
    {
        "slug":  "kape",
        "by":  "Bruno Massami",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:ManelKape2017.png"
    },
    {
        "slug":  "chimaev",
        "by":  "MMAnytt",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Khamzat_Chimaev_2022_(cropped).png"
    },
    {
        "slug":  "dvalishvili",
        "by":  "Margo Martin",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:Merab_Dvalishvili_at_UFC_316_(cropped).jpg"
    },
    {
        "slug":  "nickal",
        "by":  "TaurusEmerald",
        "lic":  "CC BY-SA 4.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Bo_Nickal_Las_Vegas_2023.jpg"
    },
    {
        "slug":  "bonfim",
        "by":  "Sexto Round",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Gabriel_Bonfim_2025.jpg"
    },
    {
        "slug":  "pantoja",
        "by":  "Sexto Round",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Pantoja_2025.jpg"
    },
    {
        "slug":  "makhachev",
        "by":  "Unknown author",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Islam_Makhachev_and_Sergey_Melikov_2025_(cropped).jpg"
    },
    {
        "slug":  "salkilld",
        "by":  "Dsdcrewsmoke",
        "lic":  "CC0",
        "licurl":  "http://creativecommons.org/publicdomain/zero/1.0/deed.en",
        "page":  "https://commons.wikimedia.org/wiki/File:Qsalkilld.png"
    },
    {
        "slug":  "yan",
        "by":  "kremlin.ru",
        "lic":  "CC BY 4.0",
        "licurl":  "https://creativecommons.org/licenses/by/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Vladimir_Putin_at_award_ceremonies_(2026-04-22)_24(cropped).jpg"
    },
    {
        "slug":  "gaethje",
        "by":  "The White House",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250,_the_mixed_martial_arts_event_produced_by_the_Ultimate_Fighting_Championship,_Sunday,_June_14,_2026,_in_the_Grand_Foyer_of_the_White_House_-_67(cropped).jpg"
    },
    {
        "slug":  "hokit",
        "by":  "U.S. Army photo by Sgt. 1st Class Brittany Primavera",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250_Press_Conference_(9747953)_(cropped).jpg"
    },
    {
        "slug":  "ulberg",
        "by":  "The White House",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:Motorcycle_stunts_on_the_South_Lawn_of_the_White_House_ahead_of_UFC_Freedom_250,_Saturday,_June_13,_2026_-_11(cropped).jpg"
    },
    {
        "slug":  "pereira",
        "by":  "U.S. Department of the Interior",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:Freedom_250_press_conference_at_the_Lincoln_Memorial_on_June_12,_2026_-_26(cropped).jpg"
    },
    {
        "slug":  "zaynukov",
        "by":  "Alidesign05",
        "lic":  "CC BY-SA 4.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:%D0%97%D0%B0%D0%B9%D0%BD%D1%83%D0%BA%D0%BE%D0%B2_%D0%9C%D0%B0%D0%B3%D0%BE%D0%BC%D0%B5%D0%B4_%D0%91%D0%B5%D0%BA%D1%88%D0%B8%D0%B5%D0%B2%D0%B8%D1%87.jpg"
    },
    {
        "slug":  "adesanya",
        "by":  "MMMAnytt",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Israel_Adesanya_at_UFC_230.jpg"
    },
    {
        "slug":  "oliveira",
        "by":  "Renan Silva",
        "lic":  "CC0",
        "licurl":  "http://creativecommons.org/publicdomain/zero/1.0/deed.en",
        "page":  "https://commons.wikimedia.org/wiki/File:Charles_Oliveira_do_Bronxs.jpg"
    },
    {
        "slug":  "zhang",
        "by":  "中国新闻网",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:%E5%BC%A0%E4%BC%9F%E4%B8%BD.png"
    },
    {
        "slug":  "nunes",
        "by":  "MMAnytt",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Ceremonial_weigh_ins_-_Amanda_Nunes_vs_Julianna_Pe%C3%B1a_UFC_269_(cropped).jpg"
    },
    {
        "slug":  "pimblett",
        "by":  "James English",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Star_Paddy_The_Baddy_Pimblett_tells_his_story_(cropped).jpg"
    },
    {
        "slug":  "holloway",
        "by":  "Cpl. Samantha Sanchez",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:Blue_Angels%27_VIP_Rider_Max_Holloway_(1)_(cropped).jpg"
    },
    {
        "slug":  "steveson",
        "by":  "Chris Hunkeler from Carlsbad, California, USA",
        "lic":  "CC BY-SA 2.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/2.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Gable_Steveson_(USA)_2018.jpg"
    },
    {
        "slug":  "shevchenko",
        "by":  "MMAnytt.se",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Valentina_Shevchenko.jpg"
    },
    {
        "slug":  "harrison",
        "by":  "Agência Brasil Fotografias",
        "lic":  "CC BY 2.0",
        "licurl":  "https://creativecommons.org/licenses/by/2.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Kayla_Harrison_Rio_2016c.jpg"
    },
    {
        "slug":  "garry",
        "by":  "Oisinvg",
        "lic":  "CC BY-SA 4.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:IanGarry.jpg"
    },
    {
        "slug":  "silva",
        "by":  "Sexto Round",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Nat%C3%A1lia_Silva_2025.jpg"
    },
    {
        "slug":  "lopes",
        "by":  "The White House",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250,_the_mixed_martial_arts_event_produced_by_the_Ultimate_Fighting_Championship,_Sunday,_June_14,_2026,_in_the_Grand_Foyer_of_the_White_House_-_31(cropped).jpg"
    },
    {
        "slug":  "topuria",
        "by":  "U.S. Army photo by Sgt. 1st Class Brittany Primavera",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250_Ceremonial_Weigh_In_(9748627)(cropped).jpg"
    },
    {
        "slug":  "gane",
        "by":  "The White House",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250,_the_mixed_martial_arts_event_produced_by_the_Ultimate_Fighting_Championship,_Sunday,_June_14,_2026,_in_the_Grand_Foyer_of_the_White_House_-_64(cropped).jpg"
    },
    {
        "slug":  "brady",
        "by":  "WEIGHING IN",
        "lic":  "CC BY 3.0",
        "licurl":  "https://creativecommons.org/licenses/by/3.0",
        "page":  "https://commons.wikimedia.org/wiki/File:SeanBrady.jpg"
    },
    {
        "slug":  "pyfer",
        "by":  "Checkin' Ringside",
        "lic":  "CC BY 4.0",
        "licurl":  "https://creativecommons.org/licenses/by/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:JoePyfer.jpg"
    },
    {
        "slug":  "van",
        "by":  "AlfredoMMA",
        "lic":  "CC BY 4.0",
        "licurl":  "https://creativecommons.org/licenses/by/4.0",
        "page":  "https://commons.wikimedia.org/wiki/File:Joshua_Van_1.png"
    },
    {
        "slug":  "dern",
        "by":  "U.S. Army 1IDSB by Sgt. 1st Class Thanh Pham",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:Thanksgiving_USO_Tour_FOS_Powidz_(10120689)(cropped).jpg"
    },
    {
        "slug":  "garcia",
        "by":  "The White House",
        "lic":  "Public domain",
        "licurl":  "",
        "page":  "https://commons.wikimedia.org/wiki/File:UFC_Freedom_250_press_conference_at_the_Lincoln_Memorial_in_Washington,_D.C.,_Friday,_June_12,_2026_-_10(cropped).jpg"
    },
    {
        "slug":  "volkanovski",
        "by":  "NAPARAZZI",
        "lic":  "CC-BY-SA-2.0",
        "licurl":  "https://creativecommons.org/licenses/by-sa/2.0/",
        "page":  "https://en.wikipedia.org/wiki/File:Volkanovski_2021_red_shirt.jpeg"
    }
];
