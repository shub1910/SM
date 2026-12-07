@RestResource(urlMapping='/samanaSFDC/payment/summary')
global with sharing class PaymentSummaryAPI {
    
    
    global class PaymentSummaryResponseWrapper {
        public Integer status_code;
        public String status_message;
        public PaymentSummaryWrapper response_data;
    }
    
     global class PaymentSummaryWrapper {
        public Decimal sellValue;
        public Integer installments;
        public Decimal totalPaid;
        public Decimal totalDemanded;
        public Integer totalNumberOfPaidInstallments;
        public Decimal balance;
        public Decimal delayPaymentCharges;
        public String currencyCode;
        public Boolean pdcPaymentPlan;
        public Decimal balanceDueCollectionProperty;
        public Decimal balanceSecuredPDC;
        public Decimal balanceDueCollectionOther;
        public Decimal pendingCollections;
        public String paymentProgress;
        public Decimal penalty;
        public Date dueDate;
        public Decimal overdueDays;
        public Map<String, InstallmentType> installmentTypes;
    }

    public class InstallmentType {
        public List<PropertyInstallmentsAPI.InstallmentDetails> nextInstallment;
        public List<PropertyInstallmentsAPI.InstallmentDetails> upcomingInstallment;
        public List<PropertyInstallmentsAPI.InstallmentDetails> overDueInstallmentList;
    }
    
    
   
    @HttpGet
    global static void getPaymentSummary() {
        
        RestResponse resp = RestContext.response;
        resp.addHeader('Content-Type', 'application/json');
        PaymentSummaryResponseWrapper response = new PaymentSummaryResponseWrapper();
        response.response_data = new PaymentSummaryWrapper();
        List<PropertyInstallmentsAPI.InstallmentDetails> installmentWrapper = new List<PropertyInstallmentsAPI.InstallmentDetails>();
        List<Id> propertyIds = new List<Id>();
        List<Id> bookingIds = new List<Id>();
        Date today = System.today();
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

            }
            
            Id propertyIdAsId = (Id) propertyId;
            Id bookingIdAsId = (Id) bookingId;
            List<Customer_Unit__c> customerUnitList = [Select Id,
                                                              Selling_Price_Inclusive_VAT__c,
                                                              Paid_Amount_Installment__c,
                                                              Realise_Collection__c,
                                                              Balance_to_Pay_Installment__c,
                                                              Un_Realized_Collection_PDCs__c,
                                                              Total_Outstanding__c,
                                                              Credit_Discount__c,
                                                              Penalty_Paid__c,
                                                              Penalty__c,
                                                              total_Property_Price__c,
                                                              Sales_Booking__r.Has_PDC_Payment_Plan__c,
                                                              Proforma_Penalty__c                                                              
                                                       From Customer_Unit__c
                                                       Where Sales_Booking__c =: bookingIdAsId];
            if (customerUnitList.isEmpty()) {
                response.status_code = 404;
                response.status_message = 'Customer Unit not found.';
            }
            
            Map<String,List<PropertyInstallmentsAPI.InstallmentDetails>> installmentTypeToAllInstallmentMap = PropertyInstallmentsAPI.createInstallmentWrapper(propertyIdAsId,bookingIdAsId,type);
            Map<String, InstallmentType> installmentTypes = new  Map<String, InstallmentType>();
            List<PropertyInstallmentsAPI.InstallmentDetails> paidInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
            List<PropertyInstallmentsAPI.InstallmentDetails> dueUnPaidInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
            List<PropertyInstallmentsAPI.InstallmentDetails> allInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
            Decimal delayPaymentChargesSum = 0;
            if(installmentTypeToAllInstallmentMap != null && installmentTypeToAllInstallmentMap.keySet().size() > 0) {
                for(String keyInstallmentType : installmentTypeToAllInstallmentMap.keySet()) {
                //if(keyInstallmentType != 'LPF') {
                    InstallmentType objInstallmentType = new InstallmentType();
                    List<PropertyInstallmentsAPI.InstallmentDetails> overDueInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
                    List<PropertyInstallmentsAPI.InstallmentDetails> allUpcomingInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
                    List<PropertyInstallmentsAPI.InstallmentDetails> nextInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
                    List<PropertyInstallmentsAPI.InstallmentDetails> upcomingInstallmentList = new List<PropertyInstallmentsAPI.InstallmentDetails>();
                    List<PropertyInstallmentsAPI.InstallmentDetails> allInstallments = installmentTypeToAllInstallmentMap.get(keyInstallmentType);
                    for (PropertyInstallmentsAPI.InstallmentDetails objPropertyInstallmentDetail: allInstallments) {
                        if(objPropertyInstallmentDetail.status == 'Fully Invoiced') {
                            paidInstallmentList.add(objPropertyInstallmentDetail);
                        }
                        else if(objPropertyInstallmentDetail.status != 'Fully Invoiced') {
                            if(objPropertyInstallmentDetail.dueDate != null) {
                                if(objPropertyInstallmentDetail.dueDate < Today) {
                                    overDueInstallmentList.add(objPropertyInstallmentDetail);
                                } 
                                else {
                                    system.debug('objPropertyInstallmentDetail.dueDate>>'+objPropertyInstallmentDetail.dueDate);
                                    allUpcomingInstallmentList.add(objPropertyInstallmentDetail);
                                }                           
                            }                       
                        }                   
                    }
                    if(!allUpcomingInstallmentList.isEmpty() && allUpcomingInstallmentList.size() > 0) {
                        PropertyInstallmentsAPI.InstallmentDetails nextInstallment = allUpcomingInstallmentList.remove(0);
                        nextInstallmentList.add(nextInstallment);
                    }            
                    upcomingInstallmentList.addAll(allUpcomingInstallmentList);
                    objInstallmentType.nextInstallment = nextInstallmentList;
                    objInstallmentType.upcomingInstallment = upcomingInstallmentList;
                    objInstallmentType.overDueInstallmentList = overDueInstallmentList;
                    installmentTypes.put(keyInstallmentType,objInstallmentType);
                //}
            }

            }
            PaymentSummaryWrapper objPaymentWrap = new PaymentSummaryWrapper();
            objPaymentWrap.sellValue = customerUnitList[0].total_Property_Price__c != null ? customerUnitList[0].total_Property_Price__c.setScale(2, RoundingMode.HALF_UP) : 0;
            objPaymentWrap.pdcPaymentPlan = customerUnitList[0].Sales_Booking__r.Has_PDC_Payment_Plan__c;
            objPaymentWrap.totalPaid = customerUnitList[0].Realise_Collection__c != null ? customerUnitList[0].Realise_Collection__c.setScale(2, RoundingMode.HALF_UP) : 0;
            objPaymentWrap.totalNumberOfPaidInstallments = paidInstallmentList.size();
            objPaymentWrap.currencyCode = 'AED';
            system.debug('allInstallmentList>>'+allInstallmentList.size());
            objPaymentWrap.installments = allInstallmentList.size();
            objPaymentWrap.delayPaymentCharges = delayPaymentChargesSum.setScale(2, RoundingMode.HALF_UP);
            objPaymentWrap.installmentTypes = installmentTypes;
            objPaymentWrap.balanceDueCollectionProperty = customerUnitList[0].Balance_to_Pay_Installment__c != null ? customerUnitList[0].Balance_to_Pay_Installment__c.setScale(2, RoundingMode.HALF_UP) : 0;
            objPaymentWrap.balanceSecuredPDC = customerUnitList[0].Un_Realized_Collection_PDCs__c != null ?customerUnitList[0].Un_Realized_Collection_PDCs__c.setScale(2, RoundingMode.HALF_UP) : 0;
            //objPaymentWrap.balanceDueCollectionOther = (customerUnitList[0].Total_Outstanding__c - customerUnitList[0].Balance_to_Pay_Installment__c);
            objPaymentWrap.balanceDueCollectionOther = (customerUnitList[0].Total_Outstanding__c == null ? 0 : customerUnitList[0].Total_Outstanding__c) -
                                                       (customerUnitList[0].Balance_to_Pay_Installment__c == null ? 0 : customerUnitList[0].Balance_to_Pay_Installment__c);
            Decimal totalPrice   = customerUnitList[0].total_Property_Price__c != null ? customerUnitList[0].total_Property_Price__c.setScale(2, RoundingMode.HALF_UP) : 0;           
            Decimal realised     = customerUnitList[0].Realise_Collection__c != null ? customerUnitList[0].Realise_Collection__c.setScale(2, RoundingMode.HALF_UP) : 0;           
            Decimal discount     = customerUnitList[0].Credit_Discount__c != null ? customerUnitList[0].Credit_Discount__c.setScale(2, RoundingMode.HALF_UP) : 0;        
            Decimal penaltyPaid  = customerUnitList[0].Penalty_Paid__c != null ? customerUnitList[0].Penalty_Paid__c.setScale(2, RoundingMode.HALF_UP) : 0;           
            //objPaymentWrap.pendingCollections = totalPrice - (realised + discount + penaltyPaid);
            objPaymentWrap.pendingCollections = totalPrice - realised;
            //objPaymentWrap.pendingCollections = customerUnitList[0].total_Property_Price__c - (customerUnitList[0].Realise_Collection__c + customerUnitList[0].Credit_Discount__c +customerUnitList[0].Penalty_Paid__c);         
            objPaymentWrap.paymentProgress = '';
            //objPaymentWrap.penalty = customerUnitList[0].Penalty__c + customerUnitList[0].Proforma_Penalty__c;
            objPaymentWrap.penalty = (customerUnitList[0].Penalty__c == null ? 0 : customerUnitList[0].Penalty__c) +
                                     (customerUnitList[0].Proforma_Penalty__c == null ? 0 : customerUnitList[0].Proforma_Penalty__c);
            objPaymentWrap.dueDate= Date.valueOf(System.Today());
            objPaymentWrap.overdueDays = 1;
            
            response.response_data = objPaymentWrap;
            response.status_code = 200;
            response.status_message = 'Success';
            resp.statusCode = 200;
            resp.responseBody = Blob.valueOf(JSON.serialize(response));
            
        } catch (Exception ex) {
            response.status_code = 500;
            response.status_message = 'Error: ' + ex.getMessage() + ' | StackTrace: ' + ex.getStackTraceString();
            resp.statusCode = 200;
            resp.responseBody = Blob.valueOf(JSON.serialize(response));
        }
        

    }
}