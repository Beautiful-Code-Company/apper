import Foundation

/// Facts about grapes and regions, used to describe a bottle from its label.
/// Built from open data (Wikidata, EU eAmbrosia, INAO) and kept small on purpose.
/// When the Sipwise server is connected, the AI answer replaces this.
enum WineKnowledge {
    struct Grape {
        let name: String
        let aliases: [String]
        let type: WineType
        let taste: Taste
        let food: String
    }

    struct Region {
        let name: String
        let aliases: [String]
        let country: String
        let type: WineType?
        let grapes: [String]
        let price: PriceLevel
        let note: String
    }

    static let grapes: [Grape] = [
        Grape(name: "Pinot Noir", aliases: ["pinot noir", "spätburgunder", "spatburgunder", "pinot nero"], type: .red, taste: Taste(body: 2, fresh: 4, tannin: 2, sweet: 1), food: "Chicken, duck, salmon, mushrooms"),
        Grape(name: "Cabernet Sauvignon", aliases: ["cabernet sauvignon", "cabernet"], type: .red, taste: Taste(body: 4, fresh: 3, tannin: 4, sweet: 1), food: "Beef, lamb, hard cheese"),
        Grape(name: "Merlot", aliases: ["merlot"], type: .red, taste: Taste(body: 3, fresh: 3, tannin: 3, sweet: 1), food: "Beef, pork, pasta"),
        Grape(name: "Syrah", aliases: ["syrah", "shiraz"], type: .red, taste: Taste(body: 4, fresh: 3, tannin: 4, sweet: 1), food: "Grilled meat, stews"),
        Grape(name: "Grenache", aliases: ["grenache", "garnacha", "cannonau"], type: .red, taste: Taste(body: 3, fresh: 3, tannin: 2, sweet: 1), food: "Pizza, tapas, grilled vegetables"),
        Grape(name: "Tempranillo", aliases: ["tempranillo", "tinta de toro", "tinto fino"], type: .red, taste: Taste(body: 4, fresh: 3, tannin: 3, sweet: 1), food: "Lamb, chorizo, roast meat"),
        Grape(name: "Sangiovese", aliases: ["sangiovese", "brunello"], type: .red, taste: Taste(body: 3, fresh: 4, tannin: 4, sweet: 1), food: "Pasta with tomato, pizza, beef"),
        Grape(name: "Nebbiolo", aliases: ["nebbiolo"], type: .red, taste: Taste(body: 4, fresh: 4, tannin: 5, sweet: 1), food: "Truffle, game, aged cheese"),
        Grape(name: "Malbec", aliases: ["malbec"], type: .red, taste: Taste(body: 4, fresh: 2, tannin: 3, sweet: 1), food: "Steak, barbecue"),
        Grape(name: "Primitivo", aliases: ["primitivo", "zinfandel"], type: .red, taste: Taste(body: 4, fresh: 2, tannin: 2, sweet: 2), food: "Barbecue, pizza"),
        Grape(name: "Gamay", aliases: ["gamay", "beaujolais"], type: .red, taste: Taste(body: 2, fresh: 4, tannin: 1, sweet: 1), food: "Charcuterie, chicken"),
        Grape(name: "Touriga Nacional", aliases: ["touriga"], type: .red, taste: Taste(body: 5, fresh: 3, tannin: 4, sweet: 1), food: "Roast meat, hard cheese"),
        Grape(name: "Riesling", aliases: ["riesling"], type: .white, taste: Taste(body: 2, fresh: 5, tannin: 0, sweet: 1), food: "Shellfish, sushi, Thai dishes"),
        Grape(name: "Chardonnay", aliases: ["chardonnay"], type: .white, taste: Taste(body: 3, fresh: 3, tannin: 0, sweet: 1), food: "Fish, chicken, creamy dishes"),
        Grape(name: "Sauvignon Blanc", aliases: ["sauvignon blanc", "sancerre", "pouilly-fumé"], type: .white, taste: Taste(body: 2, fresh: 5, tannin: 0, sweet: 1), food: "Goat's cheese, salads, fish"),
        Grape(name: "Albariño", aliases: ["albariño", "albarino", "alvarinho"], type: .white, taste: Taste(body: 2, fresh: 5, tannin: 0, sweet: 1), food: "Seafood, fish"),
        Grape(name: "Grüner Veltliner", aliases: ["grüner veltliner", "gruner veltliner", "veltliner"], type: .white, taste: Taste(body: 3, fresh: 4, tannin: 0, sweet: 1), food: "Schnitzel, vegetables, Asian food"),
        Grape(name: "Chenin Blanc", aliases: ["chenin", "vouvray"], type: .white, taste: Taste(body: 3, fresh: 5, tannin: 0, sweet: 2), food: "Pork, fish, mild curry"),
        Grape(name: "Pinot Grigio", aliases: ["pinot grigio", "pinot gris", "grauburgunder"], type: .white, taste: Taste(body: 2, fresh: 3, tannin: 0, sweet: 1), food: "Light pasta, fish, salads"),
        Grape(name: "Verdejo", aliases: ["verdejo"], type: .white, taste: Taste(body: 2, fresh: 4, tannin: 0, sweet: 1), food: "Fish, tapas"),
        Grape(name: "Gewürztraminer", aliases: ["gewürztraminer", "gewurztraminer"], type: .white, taste: Taste(body: 3, fresh: 2, tannin: 0, sweet: 2), food: "Spicy food, strong cheese"),
        Grape(name: "Glera", aliases: ["prosecco", "glera"], type: .sparkling, taste: Taste(body: 1, fresh: 4, tannin: 0, sweet: 2), food: "Aperitif, light snacks"),
    ]

    static let regions: [Region] = [
        Region(name: "Bordeaux", aliases: ["bordeaux", "médoc", "medoc", "saint-émilion", "saint-emilion", "pomerol", "pauillac", "margaux"], country: "France", type: .red, grapes: ["Merlot", "Cabernet Sauvignon"], price: .premium, note: "Blends of Merlot and Cabernet, often aged in oak."),
        Region(name: "Burgundy", aliases: ["bourgogne", "burgundy", "meursault", "chablis", "beaune", "nuits"], country: "France", type: nil, grapes: ["Pinot Noir", "Chardonnay"], price: .premium, note: "Pinot Noir reds and Chardonnay whites from small plots."),
        Region(name: "Rhône", aliases: ["côtes du rhône", "cotes du rhone", "rhône", "rhone", "châteauneuf", "chateauneuf", "crozes"], country: "France", type: .red, grapes: ["Grenache", "Syrah"], price: .mid, note: "Warm, spicy reds based on Grenache and Syrah."),
        Region(name: "Champagne", aliases: ["champagne"], country: "France", type: .sparkling, grapes: ["Chardonnay", "Pinot Noir"], price: .premium, note: "Sparkling wine made with a second fermentation in the bottle."),
        Region(name: "Loire", aliases: ["loire", "sancerre", "vouvray", "muscadet", "crémant de loire"], country: "France", type: nil, grapes: ["Sauvignon Blanc", "Chenin Blanc"], price: .mid, note: "Fresh whites and light reds from the Loire valley."),
        Region(name: "Provence", aliases: ["provence"], country: "France", type: .rose, grapes: ["Grenache", "Cinsault"], price: .mid, note: "Pale, dry rosé."),
        Region(name: "Alsace", aliases: ["alsace"], country: "France", type: .white, grapes: ["Riesling", "Gewürztraminer"], price: .mid, note: "Aromatic whites, labelled by grape."),
        Region(name: "Rioja", aliases: ["rioja"], country: "Spain", type: .red, grapes: ["Tempranillo"], price: .mid, note: "Crianza and Reserva tell you how long it was aged."),
        Region(name: "Ribera del Duero", aliases: ["ribera del duero"], country: "Spain", type: .red, grapes: ["Tempranillo"], price: .premium, note: "Powerful Tempranillo from high plains."),
        Region(name: "Rías Baixas", aliases: ["rías baixas", "rias baixas"], country: "Spain", type: .white, grapes: ["Albariño"], price: .mid, note: "Fresh, salty whites from the Atlantic coast."),
        Region(name: "Cava", aliases: ["cava"], country: "Spain", type: .sparkling, grapes: ["Macabeo", "Xarel·lo"], price: .budget, note: "Sparkling wine made like Champagne, at a lower price."),
        Region(name: "Campo de Borja", aliases: ["campo de borja", "calatayud", "cariñena"], country: "Spain", type: .red, grapes: ["Grenache"], price: .budget, note: "Juicy Garnacha, good value."),
        Region(name: "Chianti", aliases: ["chianti"], country: "Italy", type: .red, grapes: ["Sangiovese"], price: .mid, note: "Sangiovese with bright acidity. Classico is the heartland."),
        Region(name: "Piedmont", aliases: ["barolo", "barbaresco", "piemonte", "piedmont", "langhe"], country: "Italy", type: .red, grapes: ["Nebbiolo"], price: .luxury, note: "Nebbiolo: pale colour, firm tannin, long life."),
        Region(name: "Valpolicella", aliases: ["valpolicella", "amarone", "ripasso"], country: "Italy", type: .red, grapes: ["Corvina"], price: .mid, note: "From light Valpolicella to rich Amarone."),
        Region(name: "Prosecco", aliases: ["prosecco", "valdobbiadene", "conegliano"], country: "Italy", type: .sparkling, grapes: ["Glera"], price: .budget, note: "Light, fruity bubbles."),
        Region(name: "Mosel", aliases: ["mosel"], country: "Germany", type: .white, grapes: ["Riesling"], price: .mid, note: "Riesling. Trocken means dry; Kabinett, Spätlese and Auslese are riper and often sweeter."),
        Region(name: "Wachau", aliases: ["wachau", "kamptal", "kremstal"], country: "Austria", type: .white, grapes: ["Grüner Veltliner", "Riesling"], price: .mid, note: "Dry Grüner Veltliner and Riesling."),
        Region(name: "Douro", aliases: ["douro", "porto"], country: "Portugal", type: .red, grapes: ["Touriga Nacional"], price: .mid, note: "Bold reds and Port wine."),
        Region(name: "Mendoza", aliases: ["mendoza"], country: "Argentina", type: .red, grapes: ["Malbec"], price: .budget, note: "Ripe, smooth Malbec from the Andes."),
        Region(name: "Marlborough", aliases: ["marlborough"], country: "New Zealand", type: .white, grapes: ["Sauvignon Blanc"], price: .mid, note: "Very fresh, aromatic Sauvignon Blanc."),
        Region(name: "Central Otago", aliases: ["central otago"], country: "New Zealand", type: .red, grapes: ["Pinot Noir"], price: .premium, note: "Cool-climate Pinot Noir."),
        Region(name: "Napa Valley", aliases: ["napa"], country: "USA", type: .red, grapes: ["Cabernet Sauvignon"], price: .luxury, note: "Rich Cabernet Sauvignon."),
        Region(name: "California", aliases: ["california", "sonoma"], country: "USA", type: nil, grapes: ["Chardonnay", "Cabernet Sauvignon"], price: .mid, note: "Ripe, fruity wines."),
    ]
}
