/**
* @File Name : PAASTableHelper.cls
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

public class PAASTableHelper {
	public PAASTableHelper() {

    }
    
    public static List<PAASTableWrapper> paasTablePayloadRecordList;
    
    //======START PDC =================

    public static List<PAASTableWrapper> PDCCalloutData(List<PDC__c> pdcList){
        system.debug('PAASTableHelper PDCCalloutData pdcList>>'+pdcList);
        List<Exception__c> LogList= new List<Exception__c>();
        paasTablePayloadRecordList = new List<PAASTableWrapper>();
        for(PDC__c obj: pdcList){
            try{
                PAASTableWrapper  passTableWrap = new PAASTableWrapper();
                
                passTableWrap.recordId = obj.id;
                passTableWrap.businessUnitId = obj.Customer_Unit__r.Project__r.Operating_Unit__r.Business_Unit_Id__c;  //project operating unit
                passTableWrap.businessUnitName = obj.Customer_Unit__r.Project__r.Operating_Unit__r.Name;//obj.Customer_Unit__r.Name;
                passTableWrap.customerId = obj.Customer_Unit__r.Account__c;
                passTableWrap.customerName = obj.Customer_Unit__r.Account__r.Name;
                passTableWrap.projectId = obj.Customer_Unit__r.Project__c;
                passTableWrap.projectNumber = obj.Customer_Unit__r.Project__r.Project_Code__c;
                passTableWrap.projectName = obj.Customer_Unit__r.Project__r.name; 
                passTableWrap.checkId = obj.id; 
                passTableWrap.checkNumber = obj.Cheque__c;
                passTableWrap.unitId = obj.Customer_Unit__c; //obj.Receipt__r.Sales_Booking__r.Project__r.Operating_Unit__c; //customer unit
                passTableWrap.unitNumber = obj.Customer_Unit__r.Customer_Unit_Code__c; 
                passTableWrap.documentDate = yyyymmddDateTimeFormat(obj.CreatedDate);
                passTableWrap.maturityDate = yyyymmddDateTimeFormat(obj.Cheque_Date__c);
                passTableWrap.currentStatus = obj.Inventory_cheque_status__c;
                passTableWrap.lastStatusDate = yyyymmddDateTimeFormat(obj.LastModifiedDate);
                passTableWrap.remarks = obj.Remarks__c;
                passTableWrap.createdBy = obj.CreatedBy.Name;
                passTableWrap.lastUpdatedBy = obj.LastModifiedBy.Name;
                
                passTableWrap.Lines = PDCCalloutLines(obj);
            
                paasTablePayloadRecordList.add(passTableWrap);
                } catch (System.StringException ex) {
                    system.debug('ex>>' + ex.getMessage());
                    LogList.add(Logger.createExceptionLog('Exception', ex, 'Integration Exception', null));
                } catch (Exception e) {
                    system.debug('Unexpected error: ' + e.getMessage());
                    LogList.add(Logger.createExceptionLog('Exception', e, 'Integration Exception', null));
                }
        }   
        return paasTablePayloadRecordList;   
    }

    public static List<PAASTableLineWrapper> PDCCalloutLines(PDC__c obj){

        List<PAASTableLineWrapper> lineList = new List<PAASTableLineWrapper>();

        PAASTableLineWrapper line = new PAASTableLineWrapper();
        line.checkCreationDate = yyyymmddDateTimeFormat(obj.CreatedDate);
        line.documentDate=yyyymmddDateTimeFormat(obj.CreatedDate);
        line.maturityDate = yyyymmddDateTimeFormat(obj.Cheque_Date__c);
        line.statusDate = yyyymmddDateTimeFormat(obj.CreatedDate);
        line.historyStatus = obj.Inventory_cheque_status__c; // status history trck
        line.remarks = obj.Remarks__c;
        line.createdBy = obj.CreatedBy.Name;
        line.lastUpdatedBy = obj.LastModifiedBy.Name;
        
        lineList.add(line);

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

    public class PAASTableWrapper{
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

       public class PAASTableLineWrapper{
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