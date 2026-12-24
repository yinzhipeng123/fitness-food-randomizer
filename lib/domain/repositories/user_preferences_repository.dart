import '../entities/user_profile.dart';

abstract class UserPreferencesRepository {
  Future<UserProfile> loadProfile();

  Future<void> saveProfile(UserProfile profile);

  Future<void> clearProfile();
}
