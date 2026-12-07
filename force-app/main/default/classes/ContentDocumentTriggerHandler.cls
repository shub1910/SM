public class ContentDocumentTriggerHandler {

    public static void preventDelete(List<ContentDocument> oldRecords) {

        // Get user's profile
        String profileName = [
            SELECT Profile.Name 
            FROM User 
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ].Profile.Name;

        // Allow only System Administrators
        if (profileName != 'System Administrator') {
            for (ContentDocument doc : oldRecords) {
                doc.addError(Label.File_Delete_Message);
            }
        }
    }
}