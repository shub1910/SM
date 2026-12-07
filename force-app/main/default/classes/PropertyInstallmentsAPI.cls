@RestResource(urlMapping='/samanaSFDC/property/installments')
global with sharing class PropertyInstallmentsAPI {
    public static final Date today = Date.today();
    global class RequestWrapper {
        public String propertyId;
        public String bookingId;
    }
    
    global class InstallmentResponseWrapper {
        public Integer status_code;
        public String status_message;
        public Map<String,List<InstallmentDetails>> response_data;
    }
    
    global class InstallmentDetails {
        public String installmentId;  
        public string instalmentNo; 
        public String description;
        public Date installmentDate;
        public Date dueDate; 
        public String installmentCurrency;
        public Decimal installmentAmount; 
        public Decimal invoiceAmount;
        public Decimal Vat; 
        public String status; 
        public Decimal paidAmount; 
        public String dueStatus;
        public Decimal payableAmount;
        public Boolean paymentEnabled;
        public String type;
        //public POPCaseWrapper POPCase; 
    }
    
    global class POPCaseWrapper{
        public String caseNumber;
        public String status;
        public Datetime caseCreatedDate;
        
        
    }
    
    @HttpPost
    global static InstallmentResponseWrapper getInstallments() {
        
        InstallmentResponseWrapper response = new InstallmentResponseWrapper();
        response.response_data = new Map<String,List<InstallmentDetails>>();
        List<InstallmentDetails> installmentWrapper = new List<InstallmentDetails>();
        List<Id> propertyIds = new List<Id>();
        List<Id> bookingIds = new List<Id>();
        Map<String,List<InstallmentDetails>> responseMap = new Map<String,List<InstallmentDetails>>();
        try {
            RestRequest req = RestContext.request;
            system.debug('req.requestBody---'+req.requestBody);
            String requestBodyString = req.requestBody != null ? req.requestBody.toString() : '';
            Map<String, Object> bodyMap = (Map<String, Object>) JSON.deserializeUntyped(requestBodyString);
            
            String propertyId = (String) bodyMap.get('propertyId');
            String bookingId = (String) bodyMap.get('bookingId');
            String type = (String) bodyMap.get('type');
            
            if (String.isBlank(propertyId) || String.isBlank(bookingId)) {
                response.status_code = 400;
                response.status_message = 'Missing propertyId or bookingId';
                return response;
            }
            
            Id propertyIdAsId = (Id) propertyId;
            Id bookingIdAsId = (Id) bookingId;
            
            responseMap = createInstallmentWrapper(propertyIdAsId, bookingIdAsId,type);
            if (responseMap.isEmpty()) {
                response.status_code = 404;
                response.status_message = 'No installments found for the given propertyId and bookingId';
                return response;
            }
            
            response.response_data = responseMap;
            response.status_code = 200;
            response.status_message = 'Success';
            
        } catch (Exception ex) {
            response.status_code = 500;
            response.status_message = 'Error: ' + ex.getMessage() + ' | StackTrace: ' + ex.getStackTraceString();
        }
        
        return response;
    }
    
    public static Map<String,List<InstallmentDetails>> createInstallmentWrapper(Id propertyIdAsId, Id bookingIdAsId,String type) {
        List<InstallmentDetails> installmentsWrapper = new List<InstallmentDetails>();
        /*Added by Rajiv - start */
        //  List<Id> InstallmentIds = new List<Id>();
        //  List<String> likeCond = new List<String>();
        String instId;
        /*Added by Rajiv - end */
        
        if(propertyIdAsId == null || bookingIdAsId == null) {
            return new Map<String, List<InstallmentDetails>>();
        }
        
        List<Payment_Line_Item__c> installments = [
            SELECT Name, Installment__c, Payment_Date__c,
            Due_Amount_Number__c, VAT_Rate__c,
            Aggregated_Payment_Line_Item__r.Sales_Booking__c,
            Invoice_Status__c, Paid_Amount_Number__c,
            Total_Amount_Incl_VAT__c, Customer_Unit__c,
            Selected_Payment_Plan__r.Is_Furniture_Package__c,
            Balance_to_Pay__c
            FROM Payment_Line_Item__c
            WHERE Selected_Payment_Plan__r.Sales_Booking__c =:bookingIdAsId
            AND Selected_Payment_Plan__r.Customer_Unit__c =:propertyIdAsId
            AND Selected_Payment_Plan__r.Is_Active__c = true
            ORDER BY Payment_Date__c ASC
        ];
        
        
        List<Debit_Memo__c> debitMemos = [SELECT id,Status__c,Debit_Memo_Date__c,Name, 
                                          Vat__c, Debit_Amount_Number__c,Applied_Amount_Number__c,
                                          Currency__c, Debit_Memo_Type__c, Sales_Booking__c, Customer_Unit__c 
                                          FROM Debit_Memo__c 
                                          WHERE Sales_Booking__c =: bookingIdAsId 
                                          AND Customer_Unit__c =: propertyIdAsId 
                                          AND Status__c IN ('Open', 'Partially Applied') 
                                          AND Debit_Memo_Type__c LIKE '%Penalty%'];
        
        /*if (installments.isEmpty() && debitMemos.isEmpty()) {
return installmentsWrapper;
}*/
        
        Map<String,List<InstallmentDetails>> mapOfTypeToInstallments = new Map<String,List<InstallmentDetails>>();
        if(installments != null && installments.size() > 0) {
            for (Payment_Line_Item__c ins : installments) {
                Boolean isFurniture = ins.Selected_Payment_Plan__r.Is_Furniture_Package__c;
                String key = isFurniture ? 'Furniture' : 'Installment';
                Boolean includeRecord =
                    type == 'All' || String.isBlank(type) ||
                    (type == 'Installment' && !isFurniture) ||
                    (type == 'Furniture' && isFurniture);
                
                if (!includeRecord) {
                    continue;
                }
                if (!mapOfTypeToInstallments.containsKey(key)) {
                    mapOfTypeToInstallments.put(key, new List<InstallmentDetails>());
                }
                
                mapOfTypeToInstallments.get(key).add(getInstallmentDetails(ins));
                
            }
        }
        
        if(debitMemos!= null && debitMemos.size() > 0) {
            for(Debit_Memo__c dMemo :debitMemos) {
                if(type == 'LPF'||type == 'All' || type == '') {
                    String key = 'LPF';
                    InstallmentDetails detail = getInstallmentDetails(dMemo);
                    if (!mapOfTypeToInstallments.containsKey(key)) {
                        mapOfTypeToInstallments.put(key, new List<InstallmentDetails>());
                    }
                    mapOfTypeToInstallments.get(key).add(detail);
                }
                
            }
       }
        return mapOfTypeToInstallments;
        
    }
    
    public static InstallmentDetails getInstallmentDetails(Debit_Memo__c dMemo) {
        InstallmentDetails d = new InstallmentDetails();
        d.installmentId = dMemo.Id;
        d.instalmentNo = dMemo.Name;
        d.description = dMemo.Debit_Memo_Type__c;
        d.installmentDate = dMemo.Debit_Memo_Date__c;
        d.dueDate = dMemo.Debit_Memo_Date__c;
        d.installmentCurrency = dMemo.Currency__c;  
        d.installmentAmount = dMemo.Debit_Amount_Number__c != null ? dMemo.Debit_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.invoiceAmount = dMemo.Debit_Amount_Number__c != null ? dMemo.Debit_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.Vat = dMemo.Vat__c;
        d.status = dMemo.Status__c;
        d.paidAmount = dMemo.Applied_Amount_Number__c != null ? dMemo.Applied_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.payableAmount = dMemo.Debit_Amount_Number__c != null ? dMemo.Debit_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.paymentEnabled = False;
        d.type = 'Penalty';
        if (dMemo.Debit_Memo_Date__c < today) {
            d.dueStatus = 'overdue';
        } else {
            d.dueStatus = 'due';
        }
        return d;
        
    }
    
    public static InstallmentDetails getInstallmentDetails(Payment_Line_Item__c ins) {
        Map<Id,POPCaseWrapper> InstallmenttoCaseMap = new  Map<Id,POPCaseWrapper>();
        InstallmentDetails d = new InstallmentDetails();
        d.installmentId = ins.Id;
        d.instalmentNo = ins.Installment__c;
        d.description = 'Installment on ' + String.valueOf(ins.Payment_Date__c);
        d.installmentDate = ins.Payment_Date__c;
        d.dueDate = ins.Payment_Date__c;
        d.installmentCurrency = 'AED';  
        d.installmentAmount = ins.Total_Amount_Incl_VAT__c != null ? ins.Total_Amount_Incl_VAT__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.invoiceAmount = ins.Total_Amount_Incl_VAT__c != null ? ins.Total_Amount_Incl_VAT__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.Vat = ins.VAT_Rate__c;
        d.status = ins.Invoice_Status__c;
        d.paidAmount = ins.Paid_Amount_Number__c != null ? ins.Paid_Amount_Number__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.payableAmount = ins.Balance_to_Pay__c != null ? ins.Balance_to_Pay__c.setScale(2, RoundingMode.HALF_UP) : 0;
        d.paymentEnabled = False;
        d.type = ins.Selected_Payment_Plan__r.Is_Furniture_Package__c == true ? 'Furniture-Installment': ins.Installment__c == 'DP-Installment' ? 'DP' : ins.Installment__c != null ? 'Installment' : null;
        
        if(d.payableAmount <= 0){
            d.dueStatus = 'paid'; 
        }else{
            if (ins.Payment_Date__c < today && ins.Invoice_Status__c != 'Fully Invoiced') {
                d.dueStatus = 'overdue';
            } else {
                d.dueStatus = 'due';
            }
        }
        
        
        /*if(InstallmenttoCaseMap.containsKey(ins.Id) && InstallmenttoCaseMap.get(ins.Id)!=null){
d.POPCase = InstallmenttoCaseMap.get(ins.Id);
}*/
        return d;
    }
}