public class TerminateInventoryController {

    @auraEnabled
    public static Result cloneInventory(Id oldInventoryId, String newInventoryRecordString){
        Result resultRec = new Result();
        try{
            System.debug('Inside cloneInventory newInventoryRecordString ::::: '+ newInventoryRecordString);
            Inventory__c newInventoryRecord = (Inventory__c) JSON.deserialize(newInventoryRecordString, Inventory__c.class);
            newInventoryRecord.End_Dated_Inventory__c = oldInventoryId;
            Database.insert(newInventoryRecord, false);
            
            Inventory__c oldInventoryRecord = new Inventory__c(Id=oldInventoryId);
            oldInventoryRecord.End_Date__c = newInventoryRecord.Start_Date__c.addDays(-1);
            oldInventoryRecord.Inventory_Status__c = 'End Dated';
            Database.update(oldInventoryRecord, false);
            System.debug('newInventoryRecord.Id ::::: '+ newInventoryRecord.Id);
            updatePriceLists(oldInventoryId, newInventoryRecord.Id);

            resultRec.responseMsg = 'success';
            resultRec.IdOrErrorMsg = newInventoryRecord.Id;
        } catch(exception e){
            resultRec.responseMsg = 'error';
            resultRec.IdOrErrorMsg = e.getMessage();
            return resultRec;
        }
        return resultRec;
    }

    public static void updatePriceLists(Id oldInventoryId, Id newInventoryId){
    //     List<Price_List__c> priceListRecs = [SELECT Id, Inventory__c FROM Price_List__c WHERE Inventory__c= :oldInventoryId];
    //     for(Price_List__c priceListRec : priceListRecs){
    //         priceListRec.Inventory__c = newInventoryId;
    //     }
    //     Database.update(priceListRecs, false);
    }

    public class Result {
        @AuraEnabled
        public String responseMsg{ get;set; }
        @AuraEnabled
        public String IdOrErrorMsg{ get;set; }
    }
}