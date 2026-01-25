import '../pages/inventory/base_storage_page.dart';
import '../pages/inventory/ingredient_categories.dart';

/// Enrichit un ingrédient d'inventaire avec des métadonnées pour l'IA.
/// - Déduit la catégorie technique via CategoryManager.
/// - Applique les règles "cru vs transformé".
/// - Ajoute un profil de saveur et un rôle culinaire quand applicable.
Future<Map<String, dynamic>> enrichIngredientForAI(
  Ingredient item,
  String storageKey,
) async {
  final uiCategory = await CategoryManager.detectCategory(item.name, storageKey);
  final nameLower = item.name.toLowerCase();

  String state = 'inconnu';
  String? flavorProfile;
  String? role;
  bool cookingRequired = false;

  switch (uiCategory) {
    case 'fruits_legumes':
      state = 'brut';
      cookingRequired = false;
      break;
    case 'boulangerie':
      state = 'prêt_à_manger';
      cookingRequired = false;
      break;
    case 'viandes_poissons':
      if (nameLower.contains('cuit') ||
          nameLower.contains('jambon') ||
          nameLower.contains('fume') ||
          nameLower.contains('fumee') ||
          nameLower.contains('fumé')) {
        state = 'cuit';
        cookingRequired = false;
      } else {
        state = 'cru_danger';
        cookingRequired = true;
      }
      flavorProfile = 'umami/salé';
      break;
    case 'produits_laitiers_oeufs':
      state = 'prêt_à_manger';
      flavorProfile = 'gras/crémeux';
      cookingRequired = false;
      break;
    case 'condiments_epices':
      if (storageKey == 'ingredients_frigo') {
        flavorProfile = 'acide/salé';
        role = 'finition';
      } else {
        role = 'assaisonnement';
      }
      state = 'prêt_à_manger';
      cookingRequired = false;
      break;
    default:
      break;
  }

  // Règle de saveur pour les épices (liste dédiée).
  if (storageKey == 'ingredients_epices' ||
      uiCategory == 'epices_douces' ||
      uiCategory == 'epices_fortes' ||
      uiCategory == 'herbes' ||
      uiCategory == 'melanges') {
    role = 'assaisonnement';
    if (state == 'inconnu') {
      state = 'prêt_à_manger';
      cookingRequired = false;
    }
  }

  final enriched = <String, dynamic>{
    'name': item.name,
    'category_technical': uiCategory,
    'state': state,
    'must_cook': cookingRequired,
    'storage': storageKey,
  };

  if (flavorProfile != null) {
    enriched['flavor_profile'] = flavorProfile;
  }
  if (role != null) {
    enriched['role'] = role;
  }

  return enriched;
}

