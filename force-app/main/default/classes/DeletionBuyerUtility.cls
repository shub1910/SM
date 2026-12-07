public class DeletionBuyerUtility {
    @InvocableMethod(label='Denied to Delettion of Joint Buyer' description='Denied to Delettion of Joint Buyer')
    public static void addOrdeleteJointBuyers(List<Id> caseIds) {
        List<Buyer__c> buyerListToInsert = new List<Buyer__c>();
        List<Buyer__c> buyerListToDelete = new List<Buyer__c>();
        try{
           // List<Joint_Buyer__c> jointBuyerList = [SELECT Id, Buyer__c, Buyer__r.Ownership_Percentage__c, Action_Type__c FROM Joint_Buyer__c WHERE Case__c IN :caseIds];
            List<Joint_Buyer__c> jointBuyerList = [SELECT Id, Buyer__c,Ownership_Percentage__c, Action_Type__c FROM Joint_Buyer__c WHERE Case__c IN :caseIds];//Chnages done by arundhati on 29-Nov-2024 for ownership percentage

            for(Joint_Buyer__c jbRec : jointBuyerList){
                if(jbRec.Buyer__c != NULL && jbRec.Action_Type__c == 'Retained'){
                    Buyer__c buyerRec = new Buyer__c();
                    buyerRec.Id = jbRec.Buyer__c;
                    buyerRec.Ownership_Percentage__c = jbRec.Ownership_Percentage__c;
                    buyerListToInsert.add(buyerRec);
                } else if(jbRec.Action_Type__c == 'Deletion'){
                    Buyer__c buyerRec = new Buyer__c(Id = jbRec.Buyer__c);
                    buyerRec.Status__c = 'Active';
                    buyerListToDelete.add(buyerRec);
                }
            }
            List<Relationship__c> relationshipRecord = [SELECT Id, Buyer__c FROM Relationship__c WHERE Buyer__c IN :buyerListToDelete];
          //  insert buyerListToInsert;
          update buyerListToInsert;//Chnages done by Arundhati on 29-Nov-2024
            update buyerListToDelete;// Added by Kirti
            delete relationshipRecord;// Added by Kirti
        } catch(Exception e){
            Exception__c ex = new Exception__c(Message__c = e.getMessage());
            insert ex;

            // throw new AuraHandledException(e.getMessage());
            throw e;
            
        }
    }

}