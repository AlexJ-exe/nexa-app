import '../models/profile.dart';


abstract class ProfileRepository {
  Stream<List<Profile>> watchProfiles(String uid);
  Future<String> addProfile(String uid, Profile profile);
  Future<void> updateProfile(String uid, Profile profile);


  Future<void> deleteProfile(String uid, String profileId);
}
