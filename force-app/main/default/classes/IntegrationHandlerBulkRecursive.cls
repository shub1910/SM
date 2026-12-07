public without sharing class IntegrationHandlerBulkRecursive implements Queueable, Database.AllowsCallouts {
    
    private Map<String, List<SObject>> integrationTypeToRecords;
    private static final Integer recordLimit = 10;
    
    public IntegrationHandlerBulkRecursive(Map<String, List<SObject>> integrationTypeToRecords) {
        this.integrationTypeToRecords = integrationTypeToRecords;
    }
    
    public void execute(QueueableContext qc) {
        String tempType;
        List<SObject> tempLst =null;
        Map<String, List<SObject>> tempMap = new Map<String, List<SObject>>();
        if(Constants.isOracleSyncOn == true) {
            for (String integrationType : integrationTypeToRecords.keySet()) {
                if(tempLst!=null && tempLst.size()>0){
                    tempMap.put(integrationType,integrationTypeToRecords.get(integrationType) );
                }
                else{                
                    tempLst = integrationTypeToRecords.get(integrationType);
                    tempType = integrationType;
                }
            }
            
            if(tempLst!=null && tempLst.size()>0){
                if(tempLst.size()<=recordLimit)
                    OracleCalloutController.run(tempType,tempLst);
                else 
                    Database.executeBatch(new IntegrationHandlerBatchIterable(tempType,tempLst,recordLimit),recordLimit);
            }
            
            
            if(tempMap!=null && tempMap.size()>0){
                if(!Test.isRunningTest()) {
                    System.enqueueJob(new IntegrationHandlerBulkRecursive(tempMap));
                }
            }
        }
    }
}