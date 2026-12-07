trigger dctTrigger on Data_Change_Tracker__c (before delete) {
    for(Data_Change_Tracker__c dct :trigger.Old) {
        dct .addError('You cannot delete this record.');
    }
}