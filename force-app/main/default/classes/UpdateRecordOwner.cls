public without sharing class UpdateRecordOwner {

    public class InputWrapper {
        @InvocableVariable(required=true)
        public Id recordId;

        @InvocableVariable(required=true)
        public Id userId;
    }

    @InvocableMethod(label='Update Record Owner')
    public static void updateOwner(List<InputWrapper> inputs) {
        List<SObject> recordsToUpdate = new List<SObject>();

        for (InputWrapper input : inputs) {
            if (input.recordId != null && input.userId != null) {
                SObject record = input.recordId.getSObjectType().newSObject(input.recordId);
                record.put('OwnerId', input.userId);
                recordsToUpdate.add(record);
            }
        }

        if (!recordsToUpdate.isEmpty()) {
            update recordsToUpdate;
        }
    }
}