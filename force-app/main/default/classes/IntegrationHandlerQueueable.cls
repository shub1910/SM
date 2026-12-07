/*
* @Author : Jayprakash Bharti
* @CreatedDate : 19th JUL 2025
* @Description : Async integration handler
* @TestClass : IntegrationServiceTest
*/
/*****************************************************************************************************
* Version       Author      Date             Comment                                                                       
* 1.0           Jayprakash  19JUN2025        Async integration handler Logic
*****************************************************************************************************/
public without sharing class IntegrationHandlerQueueable implements Queueable, Database.AllowsCallouts{
    
    private string integrationType {get;set;}
    private List<Sobject> recordList {get;set;}
    
    public IntegrationHandlerQueueable(String integrationType, List<Sobject> recordList){
        this.integrationType = integrationType;
        this.recordList = recordList;
       
    }
    
    public void execute(QueueableContext qc){ 
        //call the integration handler methods
        
        OracleCalloutController.run(integrationType,recordList);
        /*
        recordIdSet = new set<id>();
        for(Sobject sobj: this.recordList){
            recordIdSet.add(sobj.id);
        }
        
        switch on String.valueOf(integrationType) {
            when 'PDC_Inventory_Callout' { 
                OracleCalloutController.Screen_PDCCalloutSync(new List<ID>(this.recordIdSet)); 
            }    
            when 'PropertyMaster_Callout' { 
                OracleCalloutController.Screen_PropertyMasterCallOutSync(new List<ID>(this.recordIdSet));
           }    
            when 'InvoiceSync_2Oracle' { 
                OracleCalloutController.GLInvoiceCalloutSync(new List<ID>(recordIdSet));
            }    
             
        } 
*/
    }
}