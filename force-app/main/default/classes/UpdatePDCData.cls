public class UpdatePDCData {
    
    public static void processApprovedCases(List<Case> newCases, Map<Id, Case> oldMap) {
        List<PDC__c> pdcToUpdate = new List<PDC__c>();
        Map<Id, PDCWrapper> pdcIdToWrapperMap = new Map<Id, PDCWrapper>();

        for (Case c : newCases) {
            Case old = oldMap.get(c.Id);
            if (c.PDC_Update_approved__c == true && (old == null || old.PDC_Update_approved__c == false)) {
                if (String.isNotBlank(c.JSON_data__c)) {
                    try {
                        List<PDCWrapper> wrappers = (List<PDCWrapper>) JSON.deserialize(c.JSON_data__c, List<PDCWrapper>.class);
                        
                        for (PDCWrapper w : wrappers) {
                            if (w.Id != null) {
                                PDC__c p = new PDC__c();
                                p.Id = w.Id;
                                p.Inventory_cheque_status__c = w.Status;
                                p.Hold_till_date__c = w.Hold_till_date;
                                p.Remarks__c = w.Comments;
                                p.Cheque_replacement_copy__c = w.Cheque_replacement_copy;
                                p.Case__c = c.Id;
                                
                                pdcToUpdate.add(p);
                                pdcIdToWrapperMap.put(w.Id, w);
                            }
                        }
                    } catch (Exception ex) {
                        System.debug('JSON Parsing Error: ' + ex.getMessage());
                    }
                }
            }
        }

        if (!pdcToUpdate.isEmpty()) {
            update pdcToUpdate; 
            
        
            List<PDC__c> updatedPDCs = [SELECT Id, Name, Remarks__c, Receipt__c, PDC_Receipt_status_mapping__c 
                                        FROM PDC__c 
                                        WHERE Id IN :pdcIdToWrapperMap.keySet()];
            
            Map<Id, Receipt__c> receiptsToUpdateMap = new Map<Id, Receipt__c>();

            for (PDC__c p : updatedPDCs) {
                if (p.Receipt__c != null) {
                    String oracleStatus = '';
                    if(String.isNotBlank(p.PDC_Receipt_status_mapping__c) && p.PDC_Receipt_status_mapping__c.contains('-')){
                        oracleStatus = p.PDC_Receipt_status_mapping__c.substringAfter('-');
                    }

                    Receipt__c receiptObj = new Receipt__c();
                    receiptObj.Id = p.Receipt__c; 
                    receiptObj.Oracle_Receipt_Status__c = oracleStatus;
                    receiptObj.Remarks__c = p.Remarks__c;
                    
                    receiptsToUpdateMap.put(receiptObj.Id, receiptObj);
                }
            }

            if (!receiptsToUpdateMap.isEmpty()) {
                update receiptsToUpdateMap.values();
            }
        }
    }

    public class PDCWrapper {
        public Id Id;
        public String Status;
        public date Hold_till_date;
        public String Comments;
        public Id Cheque_replacement_copy;
        public String CaseID;
    }
}