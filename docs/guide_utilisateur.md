# Guide utilisateur — TaskFlow (Cockpit Quotidien)

Bienvenue dans **TaskFlow**, votre application mobile de gestion des tâches personnelles.

## 1. Premier lancement (Écran d'accueil)

À la toute première ouverture, TaskFlow vous affiche un écran d'accueil simple et moderne (sans mot de passe) :
1. Saisissez votre **Nom d'utilisateur** (minimum 2 caractères).
2. Appuyez sur **Commencer**.

Votre nom est enregistré localement : cet écran ne vous sera plus redemandé aux lancements suivants.

## 2. Onglet 1 — « Aujourd'hui » (Cockpit Quotidien)

L'en-tête personnalisé affiche :
- Votre salutation dynamique selon l'heure (`Bonjour [Nom]`, `Bon après-midi [Nom]`, `Bonsoir [Nom]`) et la date du jour. Touchez le nom ou l'icône **crayon** pour le modifier à tout moment.
- Une **grande jauge de progression** dédiée uniquement aux tâches du jour (ex. `1/3 terminées — 33 %`).
- Un **mini-badge compact** en haut à droite indiquant la progression **globale** de tout le projet (`GLOBAL`).

Sous l'en-tête :
- Si vous avez des tâches échues non terminées, un **bandeau repliable « En retard »** apparaît en haut pour les rattraper rapidement.
- En dessous figure la liste des tâches prévues **aujourd'hui** (case à cocher, *swipe*, menu `⋮`, icône cloche et accès au détail).

## 3. Onglet 2 — « Tâches »

Cet onglet centralise toutes vos tâches :
- **Barre de recherche** instantanée (titre, description ou catégorie).
- **Filtres combinés** par état (`Toutes`, `À faire`, `Terminées`, `En retard`), **priorité** (`Haute`, `Moyenne`, `Basse`) et **catégorie**.
- **Menu de tri** (`Date limite`, `Priorité`, `Plus récentes`, `Titre (A–Z)`).
- Les tâches sont regroupées visuellement par **sections** : `En retard`, `Aujourd'hui`, `Demain`, `Cette semaine`, `Plus tard` et `Sans date`.
- Le bouton **Nettoyer terminées** supprime en un clic les tâches déjà achevées.

## 4. Onglet 3 — « Dashboard »

Le tableau de bord propose deux niveaux de lecture :
1. **Suivi jour par jour** : cinq cartes dépliables (`ExpansionTile`) pour `En retard`, `Aujourd'hui`, `Demain`, `Prochains jours` et `Sans date`, chacune affichant le ratio `Terminées / Total`, le pourcentage et une mini barre de progression. Vous pouvez cocher une tâche ou ouvrir son détail directement depuis une carte.
2. **Vue globale** : indicateur circulaire d'avancement, 4 cartes KPI (`À faire`, `Terminées`, `Aujourd'hui`, `En retard`) et barres de répartition par **priorité** et par **catégorie**.

## 5. Onglet 4 — « Catégories »

- Consultez chaque catégorie avec le nombre de tâches **à faire** et **au total**.
- **Touchez une catégorie** pour basculer vers l'onglet **Tâches** déjà filtré dessus.
- Utilisez le bouton **Catégorie** pour créer une nouvelle catégorie (nom, couleur et icône).
- Le menu **`⋮`** permet de modifier ou supprimer une catégorie (les tâches associées sont conservées sans catégorie).

## 6. Créer / modifier une tâche et activer un rappel local

Appuyez sur **Nouvelle tâche** (ou sur *Modifier* depuis une tâche) :
1. Renseignez le **Titre** (obligatoire) et une **Description** (optionnelle).
2. Choisissez le **Niveau de priorité** (`Basse`, `Moyenne`, `Haute`).
3. Définissez éventuellement une **Date limite** et une **Heure** (raccourcis *Aujourd'hui*, *Demain*, *Dans 7 jours*).
4. Dans la section **Rappel & date d'exécution**, activez l'interrupteur **Activer un rappel local** puis sélectionnez la date et l'heure souhaitées (ou les raccourcis *15 min avant*, *30 min avant*, *À l'échéance*).
   - TaskFlow programmera une notification locale **15 minutes avant** et **à l'heure exacte**.
   - Une petite **icône cloche** s'affiche sur la carte de la tâche.
   - Si vous terminez ou supprimez la tâche, la notification est automatiquement annulée.
5. Sélectionnez une **Catégorie** puis validez.

## 7. Mode clair / sombre

Appuyez sur l'icône **lune / soleil** en haut à droite pour basculer entre le thème clair et le thème sombre. Votre préférence est conservée automatiquement.
