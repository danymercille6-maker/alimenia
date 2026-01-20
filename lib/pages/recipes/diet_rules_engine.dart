// diet_rules_engine.dart

import 'generateur_ia.dart'; // Pour accéder à l'enum DietId



class DietRulesEngine {

  

  /// Retourne les instructions STRICTES et INTELLIGENTES pour chaque régime

  static String getSmartRules(DietId dietId, bool isKapha) {

    StringBuffer rules = StringBuffer();



    // 1. RÈGLES UNIVERSELLES DE GOÛT (La Police du Goût)

    rules.writeln("""

🔥 RÈGLES D'HARMONIE GUSTATIVE (PRIORITÉ ABSOLUE) :

   - Tu es un CHEF ÉTOILÉ, pas un robot.

   - RÈGLE DE LA MONO-PROTÉINE : Une seule protéine animale principale par plat.

     Interdit : Poulet + Boeuf, Porc + Poisson.

     Exception : Le porc fumé (bacon, lardon, chorizo) est accepté comme condiment.

   - RÈGLE DES SAVEURS : 

     Interdit : Poisson + Fromage (sauf Parmesan/Crème légère).

     Interdit : Viande Rouge + Fruits très sucrés (sauf Porc + Pomme/Ananas ou Canard + Orange).

   - Ne force pas un ingrédient s'il ne va pas avec le reste.

    """);



    // 2. RÈGLES SPÉCIFIQUES AU RÉGIME

    switch (dietId) {

      case DietId.KETO:

        rules.writeln("""

🥑 RÈGLES KETO (INTELLIGENTES) :

   - Objectif : Lipides élevés, Glucides très bas.

   - NE FAIS PAS : Juste ajouter du gras pour le fun (ex: pas de beurre dans le café sauf si demandé).

   - COMPOSITIONS VALIDÉES : Viandes grasses, Poissons gras, Oeufs, Avocat, Fromages, Légumes verts feuillus.

   - INTERDIT : Tous sucres, féculents (riz, pâtes, patates, pain), fruits sucrés.

   - ASTUCE CHEF : Remplace le riz par du riz de chou-fleur, les pâtes par des zoodles (courgettes).

        """);

        break;



      case DietId.MEDITERRANEAN:

        rules.writeln("""

🍅 RÈGLES MÉDITERRANÉENNES (SOLEIL & SANTÉ) :

   - Base : Huile d'olive, Légumes, Fruits, Noix, Grains entiers.

   - Protéines : Beaucoup de Poisson/Fruits de mer. Volaille modérée. Viande rouge rare.

   - HARMONIE : Utilise des herbes (origan, basilic, romarin) et de l'ail.

   - CUISSON : Privilégie l'huile d'olive, évite le beurre excessif.

        """);

        break;

        

      case DietId.VEGAN:

        rules.writeln("""

🌱 RÈGLES VÉGANES (100% VÉGÉTAL) :

   - ZÉRO produit animal (ni viande, ni lait, ni miel, ni oeufs).

   - PROTÉINES : Doit inclure une source végétale (Lentilles, Tofu, Pois chiches, Quinoa, Noix).

   - HARMONIE : Assure-toi que le plat est rassasiant et riche en saveurs (épices, umami).

        """);

        break;

      case DietId.VEGETARIAN:

        rules.writeln("""

🥗 RÈGLES VÉGÉTARIENNES (SANS VIANDE NI POISSON) :

   - INTERDIT : Viande, volaille, poisson, fruits de mer.
   - AUTORISÉ : Œufs, produits laitiers, légumineuses, tofu, noix.
   - HARMONIE : Assure-toi d'avoir une source de protéines végétales ou œufs/lait.

        """);

        break;



      default:

        // Standard

        break;

    }



    // 3. OPTION KAPHA (AYURVEDA)

    if (isKapha) {

      rules.writeln("""

🧘 OPTION KAPHA (STIMULATION & LÉGÈRETÉ) :

   - Le métabolisme est lent, il faut le réveiller.

   - PRIVILÉGIER : Chaud, Léger, Sec, Épicé, Piquant, Amer, Astringent.

   - EXCLURE : Froid, Lourd, Gras, Sucré, Salé, Acide.

   - INGRÉDIENTS TOPS : Légumes verts, Épices fortes (Poivre, Gingembre, Curcuma), Légumineuses.

   - À ÉVITER : Produits laitiers, Viandes grasses, Trop d'huile, Blé, Riz blanc.

   - CUISSON : Vapeur, Grillé, Rôti (pas de friture).

      """);

    }



    return rules.toString();

  }

}

