public class CommissionDetailOutbound {
    static final List<String> SPECIAL_TYPES = (AppSetting__mdt.getInstance('InvestorBulkDealList').Long_Text_Area_Value__c).split(',');
    public class CommissionRequest {
        public Id commissionId;
        public String action;
        public CommissionRequest(Id commissionId, String action) {
            this.commissionId = commissionId;
            this.action = action;
        }
    }

    @future(callout=true)
    public static void sendCommissionDetails(List<Id> commissionDetailIds) {
        List<CommissionRequest> requests = new List<CommissionRequest>();
        for (Id cdId : commissionDetailIds) {
            requests.add(new CommissionRequest(cdId, 'RE_PUSH'));
        }
        sendCommissionDetailsSync(requests);
    }
    
    public static void sendCommissionDetailsSync(List<CommissionRequest> requests) {
        if (requests == null || requests.isEmpty()) return;
        
        Map<String, List<Id>> idsByAction = new Map<String, List<Id>>();
        for (CommissionRequest req : requests) {
            if (req == null || req.commissionId == null || String.isBlank(req.action)) continue;
            String action = req.action.toUpperCase();
            if (!idsByAction.containsKey(action)) {
                idsByAction.put(action, new List<Id>());
            }
            idsByAction.get(action).add(req.commissionId);
        }
        for (String action : idsByAction.keySet()) {
            sendCommissionDetailsSync(idsByAction.get(action), action);
        }
    }

    public static void sendCommissionDetailsSync(List<Id> commissionDetailIds, String action) {   
        system.debug('inside sendCommissionDetailsSync');
        List<Exception__c> logList = new List<Exception__c>();
        String payload;
        String responseStr;
        List<Commission_Detail__c> records = new List<Commission_Detail__c>();

        try {
            records = [
                        SELECT
                            Id,
                            Name,
                            Type__c,
                            Comments__c,
                            Commission_Release_Percent__c,
                            Commission_Sales_Value__c,
                            React_Rule_Id__c,
                            Rule_Engine_Batch_Id__c,
                            Parent_Commission_Detail__c,
                            Parent_Commission_Detail__r.React_Rule_Id__c,
                            Parent_Commission_Detail__r.Rule_Engine_Batch_Id__c,
                            Request_Error_Message__c,
                            RecordType.DeveloperName,
                            Chief_Sales_Officer__c,
                            PV_Agent_User__c,
                            PV_HOD_User__c,
                            PVA_Manager_User__c,
                            Sales_Director_User__c,
                            Sales_Director_2__c,
                            Sales_Director_3__c,
                            TS_Agent_User__c,
                            TSA_Manager_User__c,
                            Sales_VP__c,
                            VP_of_Sales_2__c,
                            Sales_VP_3__c,
                            Prop_Consultant__c,
                            Property_Consultant_2__c,
                            Property_Consultant_3__c,
                            Sales_Booking__r.Agency__c,

                            Sales_Booking__c,
                            Sales_Booking__r.Name,
                            Sales_Booking__r.Original_Booking_Date__c,
                            Sales_Booking__r.Deal_Submission_Date__c,
                            Sales_Booking__r.Deal_Type__c,
                            Sales_Booking__r.Deal_Status__c,
                            Sales_Booking__r.Project__r.Name,
                            Sales_Booking__r.Has_ROI_Payment_Plan__c,
                            Sales_Booking__r.DP_Paid_Date__c,
                            Sales_Booking__r.Exceptional_Commission_Pricing__c,
                            Sales_Booking__r.Booking_Type__c,
                            
                            Customer_Unit__r.Selling_Price_Number__c,                  
                            Customer_Unit__c,
                            Customer_Unit__r.Name,
                            Customer_Unit__r.Unit_Price_Number__c,
                            Customer_Unit__r.Discount__c,
                            Customer_Unit__r.Discount_Amount_Number__c,
                            Customer_Unit__r.Selling_Price_Inclusive_VAT__c,
                            Customer_Unit__r.Unit_Active__c,
                            Customer_Unit__r.Admin_Fee__c,
                            Customer_Unit__r.DLD_Fee_Number__c,
                            Customer_Unit__r.Realise_Collection__c,
                            Customer_Unit__r.Unit_Type__c,
                            Customer_Unit__r.Furnitured__c,
                            Customer_Unit__r.Furniture_Pack__c,
                            Customer_Unit__r.Furniture_Package__c,
                            Customer_Unit__r.Furniture_Package__r.Price_incl_vat__c,
                            Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c,
                            Customer_Unit__r.Furniture_Package_Paid_Amount__c,
                            Customer_Unit__r.PDC_Deal__c,
                            Customer_Unit__r.Invoiced_Furniture_Package__c,
                            Customer_Unit__r.Down_payment_amount__c,
                            Customer_Unit__r.DP_Paid_Amount__c,
                            Customer_Unit__r.DP__c,
                            Customer_Unit__r.DP_Paid_per__c,
                            Customer_Unit__r.DP_OK__c,
                            Customer_Unit__r.DP_Paid_Date_Commission__c,
                            Customer_Unit__r.Shave_Off_Status__c
                        FROM Commission_Detail__c
                        WHERE Id IN :commissionDetailIds
                    ];

            if (records.isEmpty()) {
                System.debug('CommissionDetailOutbound >> No records found for given IDs.');
                return;
            }

            Set<Id> customerUnitIds = new Set<Id>();
            Set<Id> salesBookingIds = new Set<Id>();
            for (Commission_Detail__c cd : records) {
                if (cd.Customer_Unit__c != null) {
                    customerUnitIds.add(cd.Customer_Unit__c);
                }
                if (cd.Sales_Booking__c != null) {
                    salesBookingIds.add(cd.Sales_Booking__c);
                }
            }
            
            Map<Id, Boolean> cuVsPdcDealMap = new Map<Id, Boolean>();
            Map<Id, Decimal> cuVsStandardDiscountMap = new Map<Id, Decimal>();
            Map<Id, Decimal> cuVsDpPercentMap = new Map<Id, Decimal>();
            Map<Id, Decimal> cuVsPpDpPerMap = new Map<Id, Decimal>();
            Map<Id, Id> cuVsPaymentPlanMap = new Map<Id, Id>();
            Map<Id, String> cuVsPaymentPlanNameMap = new Map<Id, String>();
            Map<Id, Selected_Payment_Plan__c> cuVsFurniturePlanMap = new Map<Id, Selected_Payment_Plan__c>();
            Map<Id, Boolean> cuVsFurniturePackPaidMap = new Map<Id, Boolean>();
            Set<Id> paymentPlanIds = new Set<Id>();

            
            for (Customer_Unit__c cu : [
                SELECT Id,
                    (SELECT
                        Is_PDC_Type__c,
                        FGR_Payment_Plan__c,
                        DP_Percentage__c,
                        Payment_Plan__c,
                        Payment_Plan__r.Name,
                        Is_Furniture_Package__c,
                        Total_Amount_Inc_VAT__c,
                        Furniture_Package__r.Name,
                        Balance_Due_Collection_Property__c
                     FROM Selected_Payment_Plans__r
                     WHERE Payment_Plan__r.Name != 'DLD Payment Plan'
                     ORDER BY CreatedDate DESC)
                FROM Customer_Unit__c
                WHERE Id IN :customerUnitIds
            ]) {
                Boolean isPdc = false;

                for (Selected_Payment_Plan__c spp : cu.Selected_Payment_Plans__r) {

                    if (spp.Is_Furniture_Package__c == false) {
                        if (spp.Is_PDC_Type__c == 'Yes'){
                            isPdc = true;
                        }

                        Boolean isCrzyPaymentPlan = spp.Payment_Plan__r != null
                            && String.isNotBlank(spp.Payment_Plan__r.Name)
                            && spp.Payment_Plan__r.Name.toUpperCase().contains('CRZY');

                        Decimal ppDpPer = spp.Is_PDC_Type__c == 'Yes' ? 15 : 20;
                        if (isCrzyPaymentPlan && spp.DP_Percentage__c != null && spp.DP_Percentage__c < ppDpPer) {
                            ppDpPer = spp.DP_Percentage__c;
                        }
                        if (!cuVsPpDpPerMap.containsKey(cu.Id) || ppDpPer < cuVsPpDpPerMap.get(cu.Id)) {
                            cuVsPpDpPerMap.put(cu.Id, ppDpPer);
                        }

                        if (!cuVsDpPercentMap.containsKey(cu.Id)) {
                            cuVsDpPercentMap.put(cu.Id, spp.DP_Percentage__c);
                        }
                        if (!cuVsPaymentPlanMap.containsKey(cu.Id) && spp.Payment_Plan__c != null) {
                            cuVsPaymentPlanMap.put(cu.Id, spp.Payment_Plan__c);
                            cuVsPaymentPlanNameMap.put(cu.Id, spp.Payment_Plan__r != null ? spp.Payment_Plan__r.Name : null);
                            paymentPlanIds.add(spp.Payment_Plan__c);
                        }
                        
                    }
                        if (spp.Is_Furniture_Package__c == true && !cuVsFurniturePlanMap.containsKey(cu.Id)) {
                            cuVsFurniturePlanMap.put(cu.Id, spp);
                        }
                    
                }

                cuVsPdcDealMap.put(cu.Id, isPdc);
            }

            Set<Id> furnitureSelectedPaymentPlanIds = new Set<Id>();
            for (Selected_Payment_Plan__c spp : cuVsFurniturePlanMap.values()) {
                if (spp.Id != null) {
                    furnitureSelectedPaymentPlanIds.add(spp.Id);
                }
            }

            if (!salesBookingIds.isEmpty() && !customerUnitIds.isEmpty()) {
                for (Invoice__c inv : [
                    SELECT Id, Sales_Booking__c, Customer_Unit__c
                    FROM Invoice__c
                    WHERE Sales_Booking__c IN :salesBookingIds
                    AND Customer_Unit__c IN :customerUnitIds
                    //AND Payment_Term__r.Selected_Payment_Plan__c IN :furnitureSelectedPaymentPlanIds US-0000686 Commissions HyperCare V-1 Pruthvi
                    AND Invoice_Item_type__c = 'Furniture Pack Invoice'
                    AND Invoice_Status__c = 'Paid'
                    AND Due_Amount_Inclusive_VAT__c > 0
                    AND Cancelled__c = false
                ]) {
                    cuVsFurniturePackPaidMap.put(inv.Customer_Unit__c, true);
                }
            }

            Map<Id, Decimal> paymentPlanVsDiscountMap = new Map<Id, Decimal>();
            if (!paymentPlanIds.isEmpty()) {
                for (Eligible_Discount__c eligibleDiscount : [
                    SELECT Id, Payment_Plan__c, Total_Discount_Percent__c
                    FROM Eligible_Discount__c
                    WHERE Payment_Plan__c IN :paymentPlanIds
                    ORDER BY CreatedDate DESC
                ]) {
                    if (!paymentPlanVsDiscountMap.containsKey(eligibleDiscount.Payment_Plan__c)) {
                        paymentPlanVsDiscountMap.put(
                            eligibleDiscount.Payment_Plan__c,
                            eligibleDiscount.Total_Discount_Percent__c != null ? eligibleDiscount.Total_Discount_Percent__c : 0
                        );
                    }
                }
            }

            for (Id customerUnitId : cuVsPaymentPlanMap.keySet()) {
                Id paymentPlanId = cuVsPaymentPlanMap.get(customerUnitId);
                Decimal standardDiscount = paymentPlanVsDiscountMap.containsKey(paymentPlanId)
                    ? paymentPlanVsDiscountMap.get(paymentPlanId)
                    : 0;
                cuVsStandardDiscountMap.put(customerUnitId, standardDiscount);
            }

            List<CommissionDetailPayloadItem> payloadItems = new List<CommissionDetailPayloadItem>();
            
            for (Commission_Detail__c cd : records) {
                Decimal exceptional = cd.Sales_Booking__r.Exceptional_Commission_Pricing__c;
                Decimal sellingExcludingVat = cd.Customer_unit__r.Selling_Price_Number__c;
                Decimal sellingIncludingVat = cd.Customer_unit__r.Selling_Price_Inclusive_VAT__c;
                
                Decimal commissionBase = (exceptional != null && (sellingExcludingVat == null || exceptional < sellingExcludingVat))
                    ? exceptional
                    : sellingExcludingVat;
                
                if (cd.Customer_Unit__c == null) {
                    cd.Request_Error_Message__c = 'Customer Unit is required.';
                    continue;
                }

                if (cd.Sales_Booking__c == null) {
                    cd.Request_Error_Message__c = 'Sales Booking is required.';
                    continue;
                }
                
                CommissionDetailPayloadItem item = new CommissionDetailPayloadItem();
                item.externalSystemRefId = cd.Id;
                item.oldExternalSystemRefId = cd.Parent_Commission_Detail__c != null
                    ? String.valueOf(cd.Parent_Commission_Detail__c)
                    : null;
                item.name = cd.Name;
                item.remark = cd.Comments__c;
                item.autoApproved = String.valueOf(action).toUpperCase() != 'RE_PUSH';
                item.batchId = cd.Rule_Engine_Batch_Id__c;
                item.oldBatchId = cd.Parent_Commission_Detail__r != null
                    ? cd.Parent_Commission_Detail__r.Rule_Engine_Batch_Id__c
                    : null;
                item.ruleId = cd.Parent_Commission_Detail__r != null
                    ? cd.Parent_Commission_Detail__r.React_Rule_Id__c
                    : null;
                
                item.bookingNumber = cd.Sales_Booking__r.Name;
                item.customerUnitName = cd.Customer_Unit__r.Name;
                item.actualSaleValue = sellingExcludingVat;
                //cd.Customer_Unit__r.Unit_Price_Number__c;
                item.isDiscounted = cd.Customer_Unit__r.Discount__c != null && cd.Customer_Unit__r.Discount__c != 0;
                item.discountPercent = cd.Customer_Unit__r.Discount__c;
                item.discountAmount = null;
                item.saleValue = sellingIncludingVat;
                //cd.Customer_Unit__r.Selling_Price_Inclusive_VAT__c;
                item.commissionSalesValue = commissionBase;
                
                item.bookingDate = cd.Sales_Booking__r.Deal_Submission_Date__c != null 
                                    ? formatDate(cd.Sales_Booking__r.Deal_Submission_Date__c) : null;
                item.bookingStatus = cd.Sales_Booking__r.Deal_Status__c;
                item.unitActive = cd.Customer_Unit__r.Unit_Active__c == 'Yes';
                item.adminFee = cd.Customer_Unit__r.Admin_Fee__c;
                item.oqood = cd.Customer_Unit__r.DLD_Fee_Number__c;
                item.downPaymentAmount = cd.Customer_Unit__r.Down_payment_amount__c;
                item.dpPaidAmount = cd.Customer_Unit__r.DP_Paid_Amount__c;
                item.realizedCollection = cd.Customer_Unit__r.Realise_Collection__c;
                item.isDpOk = cd.Customer_Unit__r.DP_OK__c;
                // item.dpPercent = cd.Customer_Unit__r.DP_Paid_per__c;
                item.dpPercent = cuVsDpPercentMap.containsKey(cd.Customer_Unit__c) ? cuVsDpPercentMap.get(cd.Customer_Unit__c) : 0;
                item.dpPaidDate = cd.Customer_Unit__r.DP_Paid_Date_Commission__c;
                item.isInternal = cd.RecordType.DeveloperName == 'Internal_Commission';
                item.shaveOff = String.isBlank(cd.Customer_Unit__r.Shave_Off_Status__c)
                    ? 'true'
                    : String.valueOf(cd.Customer_Unit__r.Shave_Off_Status__c == 'Yes');
                
                item.dealType = cd.Sales_Booking__r.Deal_Type__c;
                item.commissionType = cd.Type__c;
                item.projectName = cd.Sales_Booking__r.Project__r.Name;
                item.unitTypeName = cd.Customer_Unit__r.Unit_Type__c;
                item.isInvestorOrBulkDeal = SPECIAL_TYPES.contains(cd.Sales_Booking__r?.Booking_Type__c);
                Selected_Payment_Plan__c furniturePlan = cuVsFurniturePlanMap.get(cd.Customer_Unit__c);
                if (furniturePlan != null) {
                    item.isFurniture = true;
                    item.furniturePackAmount = furniturePlan.Total_Amount_Inc_VAT__c;
                    item.furniturePackType = furniturePlan.Furniture_Package__r != null ? furniturePlan.Furniture_Package__r.Name : null;
                    // item.isFurniturePackPaid = furniturePlan.Balance_Due_Collection_Property__c != null
                    //     && furniturePlan.Balance_Due_Collection_Property__c == 0;
                } else {
                    item.isFurniture = cd.Customer_Unit__r.Furniture_Package__c != null && String.isNotBlank(cd.Customer_Unit__r.Furniture_Pack__c) ? true : false;
                    item.furniturePackAmount = cd.Customer_Unit__r.Invoiced_Furniture_Package__c;
                    item.furniturePackType = cd.Customer_Unit__r.Furniture_Pack__c;
                    // item.isFurniturePackPaid = cd.Customer_Unit__r.Furniture_Package__c != null && String.isNotBlank(cd.Customer_Unit__r.Furniture_Pack__c) && cd.Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c != null
                    //     ? ((cd.Customer_Unit__r.Furniture_Package__r.Price_After_Discount__c * 1.05) >= cd.Customer_Unit__r.Furniture_Package_Paid_Amount__c)
                    //     : false;
                }
                item.isFurniturePackPaid = cuVsFurniturePackPaidMap.containsKey(cd.Customer_Unit__c);
                
                item.is100PaymentPlan = cd.Customer_Unit__r.DP__c == 100;
                item.withRoi = cd.Sales_Booking__r.Has_ROI_Payment_Plan__c;
                item.pdcDeal = cuVsPdcDealMap.get(cd.Customer_Unit__c); //cd.Customer_Unit__r.PDC_Deal__c;
                item.ddsDeal = false;
                //item.cdPercentage = 100;
                item.cdPercentage = cd.Commission_Release_Percent__c != null ? cd.Commission_Release_Percent__c : 100;
                item.isVolentory = false;
                item.standardDiscount = cuVsStandardDiscountMap.containsKey(cd.Customer_Unit__c) ? cuVsStandardDiscountMap.get(cd.Customer_Unit__c) : 0;
                item.ppDpPer = cuVsPpDpPerMap.containsKey(cd.Customer_Unit__c) ? cuVsPpDpPerMap.get(cd.Customer_Unit__c) : 0;
                item.paymentPlanName = cuVsPaymentPlanNameMap.get(cd.Customer_Unit__c);
                item.candidate = buildCandidateCount(cd);
                List<String> validationErrors = new List<String>();
            
                if (String.isBlank(item.externalSystemRefId))
                    validationErrors.add('externalSystemRefId');
            
                if (String.isBlank(item.bookingDate))
                    validationErrors.add('bookingDate');
            
                if (item.saleValue == null)
                    validationErrors.add('saleValue');
            
                if (String.isBlank(item.dealType))
                    validationErrors.add('dealType');
            
                if (String.isBlank(item.commissionType))
                    validationErrors.add('commissionType');
            
                if (item.is100PaymentPlan == null)
                    validationErrors.add('is100PaymentPlan');
            
                if (item.withRoi == null)
                    validationErrors.add('withRoi');
            
                if (item.isDiscounted == null)
                    validationErrors.add('isDiscounted');
            
                if (item.isFurniture == null)
                    validationErrors.add('isFurniture');
            
                if (item.pdcDeal == null)
                    validationErrors.add('pdcDeal');
            
                if (item.isDiscounted && item.discountPercent == null)
                    validationErrors.add('discountPercent (required when isDiscounted=true)');
            
                if (item.isFurniture) {
                    if (String.isBlank(item.furniturePackType))
                        validationErrors.add('furniturePackType (required when isFurniture=true)');
                    if (item.furniturePackAmount == null)
                        validationErrors.add('furniturePackAmount (required when isFurniture=true)');
                }
            
                if (!validationErrors.isEmpty()) {
                    //Exception ex = new IllegalArgumentException('Missing/Invalid fields: ' + String.join(validationErrors, ', '));
                    cd.Request_Error_Message__c = 'Missing/Invalid fields: ' + String.join(validationErrors, ', ');
                    
                    //logList.add(Logger.createIntegrationExceptionLog('Exception', ex, 'Integration Validation', cd.Id, JSON.serialize(item), 'Missing/Invalid fields: ' + String.join(validationErrors, ', ')));
                    continue;
                }
            
                payloadItems.add(item);
            }
            
            if (payloadItems.isEmpty()) {
                return;
            }
            PayloadRequest pr = new PayloadRequest();
            pr.payload = payloadItems;
            pr.externalSystem = 'SALESFORCE';
            pr.action = action;
            payload = JSON.serialize(pr);
            System.debug('CommissionDetailOutbound >> payload: ' + payload);

            String authToken;
            if (!Test.isRunningTest()) {
                authToken = fetchBearerToken();
            } else {
                authToken = 'TestToken';
            }

            HttpResponse response = fireCallout(payload, authToken, 'Commission_Source', 'POST');
            responseStr = response.getBody();
            System.debug('CommissionDetailOutbound >> Response Status: ' + response.getStatusCode());
            System.debug('CommissionDetailOutbound >> Response Body: '   + responseStr);

            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {

                if (String.isNotBlank(responseStr)) {
                    OutboundResponseWrapper respWrap = (OutboundResponseWrapper) JSON.deserialize(responseStr, OutboundResponseWrapper.class);
                    
                    for(Commission_Detail__c cd: records) {
                        cd.Rule_Engine_Batch_Id__c = respWrap.externalRequestId;
                        cd.Request_Error_Message__c = null;
                         if(String.valueOf(action).toUpperCase() == 'RE_PUSH') {
                            cd.Repush_Status__c = 'Pending Approval';
                        }
                        logList.add(Logger.createIntegrationLog('INTEGRATION', payload, responseStr, 'Integration Callout', cd.Id, 'CommissionDetailOutbound', 'sendCommissionDetails', 'Success', false));
                    }
                    System.debug('CommissionDetailOutbound >> id: '               + respWrap.id);
                    System.debug('CommissionDetailOutbound >> externalRequestId: ' + respWrap.externalRequestId);
                    System.debug('CommissionDetailOutbound >> status: '            + respWrap.status);
                }

            } else {
                for(Id cdId: commissionDetailIds) {
                    logList.add(Logger.createIntegrationLog('INTEGRATION', payload, responseStr, 'Integration Callout Exception', cdId, 'CommissionDetailOutbound', 'sendCommissionDetails', 'Failure', false));
                }
            }

        } catch (Exception ex) {
            System.debug('CommissionDetailOutbound >> Exception: ' + ex.getMessage());
            for(Id cdId: commissionDetailIds) {
                logList.add(Logger.createIntegrationExceptionLog('Exception', ex, 'Integration Exception', cdId, payload, responseStr));
            }

        } finally {
            if (!logList.isEmpty()) {
                insert logList;
            }
            update records;
        }
    }

    public static String fetchBearerToken() {
        IntegrationDetails__mdt authAPIDetails;
        List<IntegrationDetails__mdt> retrievedIntegrationDetails = [SELECT Id, Endpoint__c, ClientID__c, ClientSecret__c FROM IntegrationDetails__mdt WHERE DeveloperName = 'Commission_Source_Auth' LIMIT 1];
        if(!retrievedIntegrationDetails.isEmpty()) {
            authAPIDetails = retrievedIntegrationDetails[0];
        } else {
            throw new CalloutException('Metadata not present for fetching Auth Token');
        }
        Http http = new Http();
        HttpRequest tokenReq = new HttpRequest();
        tokenReq.setEndpoint(authAPIDetails.Endpoint__c);
        tokenReq.setMethod('POST');
        tokenReq.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        tokenReq.setTimeout(120000);

        String body = '&client_id='     + EncodingUtil.urlEncode(authAPIDetails.ClientID__c,     'UTF-8')
                    + '&client_secret=' + EncodingUtil.urlEncode(authAPIDetails.ClientSecret__c, 'UTF-8');

        tokenReq.setBody(body);
        System.debug('CommissionDetailOutbound >> Token request body: ' + body);

        HttpResponse tokenRes = http.send(tokenReq);
        System.debug('CommissionDetailOutbound >> Token response status: ' + tokenRes.getStatusCode());
        System.debug('CommissionDetailOutbound >> Token response body: '   + tokenRes.getBody());

        if (tokenRes.getStatusCode() == 200) {
            Map<String, Object> tokenMap = (Map<String, Object>) JSON.deserializeUntyped(tokenRes.getBody());
            return (String) tokenMap.get('access_token');
        } else {
            throw new CalloutException(
                'CommissionDetailOutbound >> Failed to retrieve auth token. '
                + 'Status: ' + tokenRes.getStatusCode()
                + ' Body: '  + tokenRes.getBody()
            );
        }
    }

    private static HttpResponse fireCallout(String payload, String authToken, String metadataName, String method) {
        IntegrationDetails__mdt apiDetails;
        List<IntegrationDetails__mdt> retrievedIntegrationDetails = [SELECT Id, Endpoint__c, ClientID__c, ClientSecret__c FROM IntegrationDetails__mdt WHERE DeveloperName =:metadataName LIMIT 1];
        if(!retrievedIntegrationDetails.isEmpty()) {
            apiDetails = retrievedIntegrationDetails[0];
        } else {
            throw new CalloutException('Metadata not present for fetching calling API');
        }
        Http http = new Http();
        HttpRequest req = new HttpRequest();
        req.setEndpoint(apiDetails.Endpoint__c);
        req.setMethod(method);
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('Authorization', 'Bearer ' + authToken);
        
        req.setTimeout(120000);
        req.setBody(payload);

        System.debug('CommissionDetailOutbound >> Firing callout to: ' + apiDetails.Endpoint__c);
        return http.send(req);
    }

    private static Map<String, Integer> buildCandidateCount(Commission_Detail__c cd) {
        Map<String, Integer> counts = new Map<String, Integer>();

        counts.put('CSO', countPopulated(new List<Id>{ cd.Chief_Sales_Officer__c }));
        counts.put('PROMO_A', countPopulated(new List<Id>{ cd.PV_Agent_User__c }));
        counts.put('PROMO_H', countPopulated(new List<Id>{ cd.PV_HOD_User__c }));
        counts.put('PROMO_M', countPopulated(new List<Id>{ cd.PVA_Manager_User__c }));
        counts.put('SD', countPopulated(new List<Id>{
            cd.Sales_Director_User__c,
            cd.Sales_Director_2__c,
            cd.Sales_Director_3__c
        }));
        counts.put('TELE_A', countPopulated(new List<Id>{ cd.TS_Agent_User__c }));
        counts.put('TELE_M', countPopulated(new List<Id>{ cd.TSA_Manager_User__c }));
        counts.put('VP', countPopulated(new List<Id>{
            cd.Sales_VP__c,
            cd.VP_of_Sales_2__c,
            cd.Sales_VP_3__c
        }));

        Integer pcCount = countPopulated(new List<Id>{
            cd.Prop_Consultant__c,
            cd.Property_Consultant_2__c,
            cd.Property_Consultant_3__c
        });
        Boolean hasAgency = cd.Sales_Booking__r != null && cd.Sales_Booking__r.Agency__c != null;
        counts.put('PC_WB', hasAgency ? pcCount : 0);
        counts.put('PC_WOB', hasAgency ? 0 : pcCount);
        return counts;
    }

    private static Integer countPopulated(List<Id> values) {
        Integer count = 0;
        for (Id value : values) {
            if (value != null) {
                count++;
            }
        }
        return count;
    }

    private static String formatDate(Date dt) {
        if (dt == null) return null;
        return dt.year() + '-'
            + String.valueOf(Integer.valueOf(dt.month())).leftPad(2, '0') + '-'
            + String.valueOf(Integer.valueOf(dt.day())).leftPad(2, '0');
    }

    @future(callout=true)
    public static void cancelCommissionDetail(List<Id> commissionDetailIds) {
        List<Exception__c> logList = new List<Exception__c>();
        String payload;
        String responseStr;
        List<Commission_Detail__c> records = new List<Commission_Detail__c>();

        try {
            records = [SELECT Id, Name,Rule_Engine_Batch_Id__c FROM Commission_Detail__c WHERE Id IN :commissionDetailIds];

            if (records.isEmpty()) {
                System.debug('CommissionDetailOutbound >> No records found for given IDs.');
                return;
            }

            List<CommissionDetailPayloadItem> payloadItems = new List<CommissionDetailPayloadItem>();
            for(Commission_Detail__c cd: records) {
                CommissionDetailPayloadItem cpi= new CommissionDetailPayloadItem();
                cpi.externalSystemRefId = cd.Id;
                cpi.batchId = cd.Rule_Engine_Batch_Id__c;
                cpi.name = cd.Name;
                payloadItems.add(cpi);
            }
            
            PayloadRequest pr = new PayloadRequest();
            pr.payload = payloadItems;
            pr.externalSystem = 'SALESFORCE';
            pr.action = 'WITHDRAW';
            payload = JSON.serialize(pr);
            System.debug('CommissionDetailOutbound >> payload: ' + payload);

            String authToken;
            if (!Test.isRunningTest()) {
                authToken = fetchBearerToken();
            } else {
                authToken = 'TestToken';
            }

            HttpResponse response = fireCallout(payload, authToken, 'Commission_Source', 'POST');
            responseStr = response.getBody();
            System.debug('CommissionDetailOutbound >> Response Status: ' + response.getStatusCode());
            System.debug('CommissionDetailOutbound >> Response Body: '   + responseStr);

            if (response.getStatusCode() == 200 || response.getStatusCode() == 201) {
               if (String.isNotBlank(responseStr)) {
                    OutboundResponseWrapper respWrap = (OutboundResponseWrapper) JSON.deserialize(responseStr, OutboundResponseWrapper.class);
                    
                    for(Commission_Detail__c cd: records) {
                        logList.add(Logger.createIntegrationLog('INTEGRATION', payload, responseStr, 'Integration Callout', cd.Id, 'CommissionDetailOutbound', 'cancelCommissionDetail', 'Success', false));
                    }
                }

            } else {
                for(Id cdId: commissionDetailIds) {
                    logList.add(Logger.createIntegrationLog('INTEGRATION', payload, responseStr, 'Integration Callout Exception', cdId, 'CommissionDetailOutbound', 'cancelCommissionDetail', 'Failure', false));
                }
            }
            
        } catch (Exception ex) {
            for(Id cdId: commissionDetailIds) {
                logList.add(Logger.createIntegrationExceptionLog('Exception', ex, 'Integration Exception', cdId, payload, responseStr));
            }

        } finally {
            if (!logList.isEmpty()) {
                insert logList;
            }
        }
    }

    public class PayloadRequest {
        public List<CommissionDetailPayloadItem> payload;
        public String externalSystem;
        public String action;
    }
    
    public class CommissionDetailPayloadItem {
        public String externalSystemRefId;
        public String oldExternalSystemRefId;
        public String name;
        public String remark;
        public Boolean autoApproved;
        public String batchId;
        public String oldBatchId;
        public String ruleId;
        public String commissionType;
    
        // Sales Booking
        public String bookingNumber;
        public String bookingDate;
        public String bookingStatus;
        public String dealType;
        public String projectName;
        public Date dpPaidDate;
        public Boolean isInternal;
        public String shaveOff;
    
        // Customer Unit
        public String customerUnitName;
        public String unitTypeName;
    
        public Decimal actualSaleValue;
        public Decimal saleValue;
        public Decimal commissionSalesValue;
    
        public Boolean unitActive;
    
        public Decimal adminFee;
        public Decimal oqood;
    
        public Decimal downPaymentAmount;
        public Decimal dpPaidAmount;
        public Decimal realizedCollection;
        public Boolean isDpOk;
        public Decimal dpPercent;
    
        // Discount
        public Boolean isDiscounted;
        public Decimal discountPercent;
        public Decimal discountAmount;
    
        // Furniture
        public Boolean isFurniture;
        public Decimal furniturePackAmount;
        public String furniturePackType;
        public Boolean isFurniturePackPaid;
    
        // Payment Plan
        public Boolean is100PaymentPlan;
        public Boolean withRoi;
        public Boolean pdcDeal;
        public Boolean ddsDeal;
        public Decimal cdPercentage;
        public Boolean isVolentory;

        public Decimal standardDiscount;
        public Decimal ppDpPer;
        public String paymentPlanName;
        public Map<String, Integer> candidate;
        public Boolean isInvestorOrBulkDeal;

    }

    public class OutboundResponseWrapper {
        public String id;
        public String externalRequestId;
        public String status;
    }
}