import '../l10n/app_localizations.dart';

/// Display name of a category. The sheet stores the names the template seeded
/// (English); those are shown translated, while the user's own names and
/// renamed categories are shown as written. Display only: never write the
/// result back to the sheet.
String categoryLabel(AppLocalizations t, String name) {
  switch (name.trim().toLowerCase()) {
    case 'groceries':
      return t.categoryGroceries;
    case 'dining out':
      return t.categoryDiningOut;
    case 'transport':
      return t.categoryTransport;
    case 'entertainment':
      return t.categoryEntertainment;
    case 'shopping':
      return t.categoryShopping;
    case 'health':
      return t.categoryHealth;
    case 'travel':
      return t.categoryTravel;
    case 'subscriptions':
      return t.categorySubscriptions;
    case 'education':
      return t.categoryEducation;
    case 'gifts':
      return t.categoryGifts;
    case 'family':
      return t.categoryFamily;
    case 'pets':
      return t.categoryPets;
    case 'hobbies':
      return t.categoryHobbies;
    case 'personal care':
      return t.categoryPersonalCare;
    case 'fees':
      return t.categoryFees;
    case 'other':
      return t.categoryOther;
    case 'rent / mortgage':
      return t.categoryRentMortgage;
    case 'utilities':
      return t.categoryUtilities;
    case 'insurance':
      return t.categoryInsurance;
    case 'phone':
      return t.categoryPhone;
    case 'internet':
      return t.categoryInternet;
    case 'transport pass':
      return t.categoryTransportPass;
    default:
      return name;
  }
}
