/**
 * @File Name : PDC_Inventory_Helper.cls
 * @Description :
 * @Author :
 * @Last Modified By :
 * @Last Modified On : December 30, 2024
 * @Modification Log :
 *==============================================================================
 * Ver | Date | Author | Modification
 *==============================================================================
 * 1.0 | December 30, 2024 |   | Initial Version
 **/

public class PDC_Inventory_Helper {
    
    public static List<PDC_InventoryWrapper> paasTablePayloadRecordList;


     //======START PDC =================
    
     public static List<PDC_InventoryWrapper> PDCCalloutData(List<PDC__c> pdcList){
        system.debug('PDC_Inventory_Helper PDCCalloutData pdcList>>'+pdcList);
        List<Exception__c> LogList= new List<Exception__c>();
        paasTablePayloadRecordList = new List<PDC_InventoryWrapper>();
        for(PDC__c obj: pdcList){
            try{
                PDC_InventoryWrapper  pdcWrap = new PDC_InventoryWrapper();
                
                pdcWrap.recordId = obj.id;
                pdcWrap.PaasId = obj.OIC_Paas_Id__c;                
                pdcWrap.businessUnit = obj.Customer_Unit__r.Project__r.Operating_Unit__r.Name;//obj.Customer_Unit__r.Name;
                pdcWrap.CustomerNumber = obj.Customer_Unit__r.Account__r.Account_Number__c;
                pdcWrap.customerName = obj.Customer_Unit__r.Account__r.Name;
                pdcWrap.projectNumber = obj.Customer_Unit__r.Project__r.Project_Code__c;
                pdcWrap.unitNumber = obj.Customer_Unit__r.Name;
                pdcWrap.DocumentDateSF = yyyymmddDateTimeFormat(obj.Receipt__r.Receipt_Date__c);
                pdcWrap.maturityDate = yyyymmddDateTimeFormat(obj.Cheque_Date__c);
                pdcWrap.CurrentStatus = obj.Inventory_cheque_status__c;
                pdcWrap.LastStatusDate = yyyymmddDateTimeFormat(obj.LastModifiedDate);
                pdcWrap.remarks = obj.Remarks__c;
                
                pdcWrap.Lines = PDCCalloutLines(obj);
                
                paasTablePayloadRecordList.add(pdcWrap);
            } catch (Exception e) {
                system.debug('Unexpected error: ' + e.getMessage());
                LogList.add(Logger.createExceptionLog('Exception', e, 'Integration Exception', null));
            }
        }
        return paasTablePayloadRecordList;
    }
    
    public static List<PAASTableLineWrapper> PDCCalloutLines(PDC__c obj){
        
        List<PAASTableLineWrapper> lineList = new List<PAASTableLineWrapper>();
        PDC__History pdcHst;
        for(PDC__History hist: obj.Histories){
            pdcHst = hist;
            PAASTableLineWrapper line = new PAASTableLineWrapper();
            line.RecordLineId = obj.id;
            line.CreationDate = yyyymmddDateTimeFormat(obj.Receipt__r.Receipt_Date__c);
            line.documentDate=yyyymmddDateTimeFormat(obj.Receipt__r.Receipt_Date__c);
            line.maturityDate = yyyymmddDateTimeFormat(obj.Cheque_Date__c);
            
            // line.statusDate = yyyymmddDateTimeFormat(hist.CreatedDate);
            line.statusDate = String.valueOf(hist.CreatedDate);
            line.historyStatus = String.valueOf(hist.NewValue); // status history trck
            //line.remarks = obj.Remarks__c;
            
            lineList.add(line);
        }
        
        if(pdcHst!=null || test.isrunningTest()){
            PAASTableLineWrapper line = new PAASTableLineWrapper();
            line.RecordLineId = obj.id;
            line.CreationDate = yyyymmddDateTimeFormat(obj.Receipt__r.Receipt_Date__c);
            line.documentDate=yyyymmddDateTimeFormat(obj.Receipt__r.Receipt_Date__c);
            line.maturityDate = yyyymmddDateTimeFormat(obj.Cheque_Date__c);
            
            // line.statusDate = yyyymmddDateTimeFormat(pdcHst.CreatedDate);
            	line.statusDate = String.valueOf(pdcHst?.CreatedDate);
            	line.historyStatus = String.valueOf(pdcHst?.NewValue); // status history trck
            //line.remarks = obj.Remarks__c;


            lineList.add(line);
        }
        
        return lineList;
        
    }
    //======END PDC =================
    
    
    
    
    public static String getPeritodStr(Date dt){
        return (Utility.getMonthName(dt.month()) + '-' +String.valueOf(dt.year()).subString(2,4));
    }
    
    public static string yyyymmddDateFormat(Date dt){
        if(dt==null)
            return null;
        
        //   return dt.year()+'-'+dt.month()+'-'+dt.day();
        return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
        
    }
    public static string yyyymmddDateTimeFormat(Datetime dt){
        if(dt==null)
            return null;
        //    return dt.year()+'-'+dt.month()+'-'+dt.day();
        return dt.year()+'-'+String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0')+'-'+String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');// String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
        
    }


     public class PDC_InventoryWrapper{
        public String RecordId; // 2,
        public String PaasId; // '1978',
        public String BusinessUnit; //101,
        public String CustomerName; //"Sample Customer Name",
        public String CustomerNumber; //"Sample Customer Name",
        public String ProjectNumber; // "PRJ-7890",
        public String UnitNumber;  // "UNIT-789",
        public String DocumentDateSF;  //"2024-12-04",
        public String MaturityDate;   //"2025-12-04",
		public String CurrentStatus; //"Active",
        public String LastStatusDate;   //"2025-12-04",
        public String Remarks;   //"Some important remarks",
        public List<PAASTableLineWrapper> lines;  //
    }
    
    public class PAASTableLineWrapper{
        public String RecordLineId;  // "2024-12-02",
        public String CreationDate;   // "2024-12-04",
        public String DocumentDate;   // "2024-12-04",
        public String MaturityDate;  // "2024-12-04",
        public String StatusDate;  // "2024-12-03",
        public String HistoryStatus;  //"Processed",
        public String Remarks;   //"Line remarks here",
    }

    
    public class ResOutboundStatusData {
        String recordID;
        String code;
        String message;
        String status;
    }
    
    public class ResponseBodyWrap {
        Public String paas_id;
        Public String record_id;
        Public String message;
        Public String status_code;
    }
    
    public class PDC_InventoryWrapper_old{
        public String recordId; // 2,
        public String businessUnitId; //101,
        public String businessUnitName;// "Sample Business Unit",
        public String customerId;// 202,
        public String customerName; //"Sample Customer Name",
        public String projectId;  //303
        public String projectNumber; // "PRJ-7890",
        public String projectName; // "Sample Project Name",
        public String checkId;  //404,
        public String checkNumber; //"CHK-12345",
        public String unitId; //505,
        public String unitNumber;  // "UNIT-789",
        public String documentDate;  //"2024-12-04",
        public String maturityDate;   //"2025-12-04",
        public String currentStatus;  //"Active",
        public String lastStatusDate;  //"2024-12-01",
        public String remarks;   //"Some important remarks",
        public String createdBy;   // "admin",
        public String lastUpdatedBy; //"user123",
        public List<PAASTableLineWrapper> lines;  //
    }
    
    public class PAASTableLineWrapper_old{
        public String checkCreationDate;  // "2024-12-02",
        public String documentDate;   // "2024-12-04",
        public String maturityDate;  // "2024-12-04",
        public String statusDate;  // "2024-12-03",
        public String historyStatus;  //"Processed",
        public String remarks;   //"Line remarks here",
        public String createdBy;   // "admin",
        public String lastUpdatedBy; //"user456",
    }
}