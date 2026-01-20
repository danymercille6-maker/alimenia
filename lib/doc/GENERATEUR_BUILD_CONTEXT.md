# Générateur IA — Méthode `build`

Copie du bloc `build` (avec `BuildContext`) pour référence.

```dart
  @override
  Widget build(BuildContext context) {
    // Recharger l'inventaire quand la page est construite (si ce n'est pas déjà en cours de chargement)
    // Cela garantit que les nouveaux items ajoutés depuis la liste d'épicerie sont visibles
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isLoading) {
        _loadAllInventories();
      }
    });
    
    final colorScheme = Theme.of(context).colorScheme;
    final displayIngredients = _allInventoryIngredients;

    const maxAllowedIngredients = 6.0;
    final maxIngredients = displayIngredients.isEmpty
        ? maxAllowedIngredients
        : displayIngredients.length
            .toDouble()
            .clamp(2.0, maxAllowedIngredients);

    if (_numberOfIngredients > maxIngredients.round()) {
      _numberOfIngredients = maxIngredients.round();
    }

    final sliderValue =
        _numberOfIngredients.toDouble().clamp(2.0, maxIngredients);
    final sliderDivisions = (maxIngredients - 2).round().clamp(1, 4);

    final showIngredientSlider =
        _ingredientMode != IngredientMode.free && !_allowRandomIngredients;

    return PageGuideWidget(
      pageType: PageGuideType.recipeGenerator,
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: true,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocalizations.instance.recipeGenerator.toUpperCase(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            if (_allInventoryIngredients.isNotEmpty)
              Text(
                '${_allInventoryIngredients.length} INGRÉDIENT${_allInventoryIngredients.length > 1 ? 'S' : ''} DISPONIBLE${_allInventoryIngredients.length > 1 ? 'S' : ''}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white70,
                ),
              ),
          ],
        ),
        elevation: 0,
        actions: [
          if (_generatedRecipe != null)
            TextButton(
              onPressed: _isLoading ? null : _generateRecipe,
              child: const Text(
                'RÉGÉNÉRER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              switch (value) {
                case 'preferences':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FoodPreferencesPage(),
                    ),
                  ).then((_) async {
                    await Future.delayed(const Duration(milliseconds: 100));
                    await _loadAllPreferences();
                    if (mounted) {
                      setState(() {
                        _preferencesCardRebuildCounter++;
                      });
                    }
                  });
                  break;
                case 'inventory':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BaseStoragePage(
                        title: 'Garde-manger',
                        storageKey: 'ingredients_gardemanger',
                        itemType: 'ingrédient',
                        emptyMessage: 'Votre garde-manger est vide.',
                        icon: Icons.inventory_2_rounded,
                      ),
                    ),
                  ).then((_) {
                    _loadAllInventories();
                  });
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'preferences',
                child: Text(
                  AppLocalizations.instance.preferences.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'inventory',
                child: Text(
                  AppLocalizations.instance.inventory.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), // Réduit selon baseUnit
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Préférences
            _buildPreferencesCard(
              colorScheme: colorScheme,
            ),

            const SizedBox(height: 10), // Réduit de 16 à 10 (baseUnit)

            // Section Aperçu des Ingrédients
            // Section Mode d'Ingrédients
            _buildIngredientModeCard(colorScheme),

            const SizedBox(height: 10), // Réduit de 16 à 10

            // Section Paramètres
            _buildParametersCard(
              colorScheme: colorScheme,
              sliderValue: sliderValue,
              maxIngredients: maxIngredients,
              sliderDivisions: sliderDivisions,
              showIngredientSlider: showIngredientSlider,
            ),

            const SizedBox(height: 10), // Réduit de 16 à 10

            // Bouton Générer
            _buildGenerateButton(colorScheme),

            const SizedBox(height: 10), // Réduit de 16 à 10

            // Affichage de la recette
            if (_parsedRecipes != null && _parsedRecipes!.isNotEmpty) 
              _buildRecipeCard(colorScheme),

            // Indicateur de chargement
            if (_isLoading) _buildLoadingIndicator(),
          ],
        ),
      ),
      ),
    );
  }
```

