@isTest
private class CommissionDetailAPITest {
    @testSetup
    static void setupData() {
        Sales_Booking__c sb = new Sales_Booking__c(OQOOD_Registration_Date__c = Date.today().addDays(-2));
        insert sb;
        
        Id currentUserId = UserInfo.getUserId();
        Commission_Detail__c cd = new Commission_Detail__c(
            Sales_Booking__c = sb.Id,
            Prop_Consultant__c = currentUserId,
            Property_Consultant_2__c = currentUserId,
            Property_Consultant_3__c = currentUserId,
            Sales_Director_User__c = currentUserId,
            Sales_VP__c = currentUserId,
            Chief_Sales_Officer__c = currentUserId,
            PV_Agent_User__c = currentUserId,
            PVA_Manager_User__c = currentUserId,
            PV_HOD_User__c = currentUserId,
            TS_Agent_User__c = currentUserId,
            TSA_Manager_User__c = currentUserId
        );
        insert cd;
        insert new CommissionPayable__c(CommissionDetail__c = cd.Id, Is_Active__c = true, Commission_Amount__c = 100);
    }
    
    @isTest
    static void testApprovedRequest() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        CommissionDetailAPI.Adjustment adj = new CommissionDetailAPI.Adjustment();
        adj.type = 'Bonus';
        adj.amount = 100.0;
        
        CommissionDetailAPI.Payables payPC = new CommissionDetailAPI.Payables();
        payPC.supplierType = 'PC_WOB';
        payPC.commissionAmount = 1000.0;
        payPC.splitCount = 3;
        payPC.commissionPercent = 10.0;
        payPC.finalAmount = 1100.0;
        
        CommissionDetailAPI.Payables paySD = new CommissionDetailAPI.Payables();
        paySD.supplierType = 'SD';
        paySD.commissionAmount = 1500.0;
        paySD.commissionPercent = 15.0;
        paySD.finalAmount = 1650.0;
        
        CommissionDetailAPI.Payables payVP = new CommissionDetailAPI.Payables();
        payVP.supplierType = 'VP';
        payVP.commissionAmount = 2000.0;
        payVP.commissionPercent = 20.0;
        payVP.finalAmount = 2200.0;
        
        CommissionDetailAPI.Payables payCSO = new CommissionDetailAPI.Payables();
        payCSO.supplierType = 'CSO';
        payCSO.commissionAmount = 2500.0;
        payCSO.commissionPercent = 25.0;
        payCSO.finalAmount = 2750.0;
        
        CommissionDetailAPI.Payables payPromoA = new CommissionDetailAPI.Payables();
        payPromoA.supplierType = 'PROMO_A';
        payPromoA.commissionAmount = 500.0;
        payPromoA.commissionPercent = 5.0;
        payPromoA.finalAmount = 550.0;
        
        CommissionDetailAPI.Payables payPromoM = new CommissionDetailAPI.Payables();
        payPromoM.supplierType = 'PROMO_M';
        payPromoM.commissionAmount = 750.0;
        payPromoM.commissionPercent = 7.5;
        payPromoM.finalAmount = 825.0;
        
        CommissionDetailAPI.Payables payPromoH = new CommissionDetailAPI.Payables();
        payPromoH.supplierType = 'PROMO_H';
        payPromoH.commissionAmount = 750.0;
        payPromoH.commissionPercent = 7.5;
        payPromoH.finalAmount = 825.0;
        
        CommissionDetailAPI.Payables payTeleA = new CommissionDetailAPI.Payables();
        payTeleA.supplierType = 'TELE_A';
        payTeleA.commissionAmount = 300.0;
        payTeleA.commissionPercent = 3.0;
        payTeleA.finalAmount = 330.0;
        
        CommissionDetailAPI.Payables payTeleM = new CommissionDetailAPI.Payables();
        payTeleM.supplierType = 'TELE_M';
        payTeleM.commissionAmount = 450.0;
        payTeleM.commissionPercent = 4.5;
        payTeleM.finalAmount = 495.0;
        
        CommissionDetailAPI.Adjustment deduction = new CommissionDetailAPI.Adjustment();
        deduction.type = 'Deduction';
        deduction.amount = 50.0;

        CommissionDetailAPI.Adjustment nullAmountAdj = new CommissionDetailAPI.Adjustment();
        nullAmountAdj.type = 'Bonus';

        payPC.adjustment = new List<CommissionDetailAPI.Adjustment>{adj, deduction, nullAmountAdj};
        paySD.adjustment = new List<CommissionDetailAPI.Adjustment>{adj, deduction};
        CommissionDetailAPI.RequestWrapper rw = new CommissionDetailAPI.RequestWrapper();
        rw.commissionDetailId = cd.Id;
        rw.status = 'APPROVED';
        rw.description = 'Test Approval';
        rw.ruleId = 'RULE-APPROVED-123';
        rw.payables = new List<CommissionDetailAPI.Payables>{payPC, paySD, payVP, payCSO, payPromoA, payPromoM, payPromoH, payTeleA, payTeleM};
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/syncCommissionDetail/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(new List<CommissionDetailAPI.RequestWrapper>{rw}));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        Test.startTest();
        CommissionDetailAPI.updateCommissionDetail();
        Test.stopTest();
        System.assertNotEquals(null, RestContext.response.responseBody);
        Commission_Detail__c updatedCd = [SELECT React_Rule_Id__c FROM Commission_Detail__c WHERE Id = :cd.Id];
        System.assertEquals('RULE-APPROVED-123', updatedCd.React_Rule_Id__c);
    }

    @isTest
    static void testApprovedWithoutSalesBooking() {
        Commission_Detail__c cd = new Commission_Detail__c(Prop_Consultant__c = UserInfo.getUserId());
        insert cd;

        CommissionDetailAPI.Payables payPC = new CommissionDetailAPI.Payables();
        payPC.supplierType = 'PC_WOB';
        payPC.commissionAmount = 1000.0;
        payPC.splitCount = 1;

        CommissionDetailAPI.RequestWrapper rw = new CommissionDetailAPI.RequestWrapper();
        rw.commissionDetailId = cd.Id;
        rw.status = 'APPROVED';
        rw.description = 'Approval without booking';
        rw.payables = new List<CommissionDetailAPI.Payables>{payPC};
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/syncCommissionDetail/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(new List<CommissionDetailAPI.RequestWrapper>{rw}));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        Test.startTest();
        CommissionDetailAPI.updateCommissionDetail();
        Test.stopTest();
        System.assertNotEquals(null, RestContext.response.responseBody);
    }

    @isTest
    static void testSdAndVpSplitCountLimitsAssignments() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        Id userId = UserInfo.getUserId();
        update new Commission_Detail__c(
            Id = cd.Id,
            Sales_Director_2__c = userId,
            Sales_Director_3__c = userId,
            VP_of_Sales_2__c = userId,
            Sales_VP_3__c = userId
        );

        CommissionDetailAPI.Adjustment bonus = new CommissionDetailAPI.Adjustment();
        bonus.type = 'Bonus';
        bonus.amount = 20;
        CommissionDetailAPI.Adjustment deduction = new CommissionDetailAPI.Adjustment();
        deduction.type = 'Deduction';
        deduction.amount = 5;

        CommissionDetailAPI.Payables sd = new CommissionDetailAPI.Payables();
        sd.supplierType = 'SD';
        sd.splitCount = 2;
        sd.commissionAmount = 305.25;
        sd.commissionPercent = 0.075;
        sd.adjustment = new List<CommissionDetailAPI.Adjustment>{bonus, deduction};

        CommissionDetailAPI.Payables vp = new CommissionDetailAPI.Payables();
        vp.supplierType = 'VP';
        vp.splitCount = 2;
        vp.commissionAmount = 203.5;
        vp.commissionPercent = 0.05;
        vp.adjustment = new List<CommissionDetailAPI.Adjustment>{bonus, deduction};

        sendApprovedRequest(cd.Id, new List<CommissionDetailAPI.Payables>{sd, vp});

        Commission_Detail__c result = [
            SELECT Sales_Director_Amount__c, Sales_Director_2_Amount__c, Sales_Director_3_Amount__c,
                   Sales_Director__c, Sales_Director_1_Bonus_Amount_1__c, Sales_Director_2_Bonus_Amount_1__c,
                   Sales_Director_1_Deduction_Amount__c, Sales_Director_2_Deduction_Amount__c,
                   VP_of_Sales_Amount__c, VP_of_Sales2_Amount__c, VP_of_Sales3_Amount__c,
                   VP_of_Sales__c, Sales_VP_1_Bonus_Amount_1__c, Sales_VP_2_Bonus_Amount_1__c,
                   Sales_VP_1_Deduction_Amount__c, Sales_VP_2_Deduction_Amount__c
            FROM Commission_Detail__c WHERE Id = :cd.Id
        ];
        System.assertEquals(305.25, result.Sales_Director_Amount__c);
        System.assertEquals(305.25, result.Sales_Director_2_Amount__c);
        System.assertEquals(null, result.Sales_Director_3_Amount__c);
        System.assertEquals(0.075, result.Sales_Director__c);
        System.assertEquals(20, result.Sales_Director_1_Bonus_Amount_1__c);
        System.assertEquals(20, result.Sales_Director_2_Bonus_Amount_1__c);
        System.assertEquals(5, result.Sales_Director_1_Deduction_Amount__c);
        System.assertEquals(5, result.Sales_Director_2_Deduction_Amount__c);
        System.assertEquals(203.5, result.VP_of_Sales_Amount__c);
        System.assertEquals(203.5, result.VP_of_Sales2_Amount__c);
        System.assertEquals(null, result.VP_of_Sales3_Amount__c);
        System.assertEquals(0.05, result.VP_of_Sales__c);
        System.assertEquals(20, result.Sales_VP_1_Bonus_Amount_1__c);
        System.assertEquals(20, result.Sales_VP_2_Bonus_Amount_1__c);
        System.assertEquals(5, result.Sales_VP_1_Deduction_Amount__c);
        System.assertEquals(5, result.Sales_VP_2_Deduction_Amount__c);
    }

    @isTest
    static void testSdAndVpSkipMissingFirstRecipient() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        Id userId = UserInfo.getUserId();
        update new Commission_Detail__c(
            Id = cd.Id,
            Sales_Director_User__c = null,
            Sales_Director_2__c = userId,
            Sales_Director_3__c = userId,
            Sales_VP__c = null,
            VP_of_Sales_2__c = userId,
            Sales_VP_3__c = userId
        );

        CommissionDetailAPI.Adjustment bonus = new CommissionDetailAPI.Adjustment();
        bonus.type = 'Bonus';
        bonus.amount = 20;
        CommissionDetailAPI.Adjustment deduction = new CommissionDetailAPI.Adjustment();
        deduction.type = 'Deduction';
        deduction.amount = 5;

        CommissionDetailAPI.Payables sd = new CommissionDetailAPI.Payables();
        sd.supplierType = 'SD';
        sd.splitCount = 2;
        sd.commissionAmount = 305.25;
        sd.commissionPercent = 0.075;
        sd.adjustment = new List<CommissionDetailAPI.Adjustment>{bonus, deduction};

        CommissionDetailAPI.Payables vp = new CommissionDetailAPI.Payables();
        vp.supplierType = 'VP';
        vp.splitCount = 2;
        vp.commissionAmount = 203.5;
        vp.commissionPercent = 0.05;
        vp.adjustment = new List<CommissionDetailAPI.Adjustment>{bonus, deduction};

        sendApprovedRequest(cd.Id, new List<CommissionDetailAPI.Payables>{sd, vp});

        Commission_Detail__c result = [
            SELECT Sales_Director_Amount__c, Sales_Director_2_Amount__c, Sales_Director_3_Amount__c,
                   Sales_Director__c, Sales_Director_3_Bonus_Amount_1__c, Sales_Director_3_Deduction_Amount__c,
                   VP_of_Sales_Amount__c, VP_of_Sales2_Amount__c, VP_of_Sales3_Amount__c,
                   VP_of_Sales__c, Sales_VP_3_Bonus_Amount_1_c__c, Sales_VP_3_Deduction_Amount__c
            FROM Commission_Detail__c WHERE Id = :cd.Id
        ];
        System.assertEquals(null, result.Sales_Director_Amount__c);
        System.assertEquals(305.25, result.Sales_Director_2_Amount__c);
        System.assertEquals(305.25, result.Sales_Director_3_Amount__c);
        System.assertEquals(0.075, result.Sales_Director__c);
        System.assertEquals(20, result.Sales_Director_3_Bonus_Amount_1__c);
        System.assertEquals(5, result.Sales_Director_3_Deduction_Amount__c);
        System.assertEquals(null, result.VP_of_Sales_Amount__c);
        System.assertEquals(203.5, result.VP_of_Sales2_Amount__c);
        System.assertEquals(203.5, result.VP_of_Sales3_Amount__c);
        System.assertEquals(0.05, result.VP_of_Sales__c);
        System.assertEquals(20, result.Sales_VP_3_Bonus_Amount_1_c__c);
        System.assertEquals(5, result.Sales_VP_3_Deduction_Amount__c);
    }

    private static void sendApprovedRequest(Id commissionDetailId, List<CommissionDetailAPI.Payables> payables) {
        CommissionDetailAPI.RequestWrapper body = new CommissionDetailAPI.RequestWrapper();
        body.commissionDetailId = commissionDetailId;
        body.status = 'APPROVED';
        body.payables = payables;

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/syncCommissionDetail/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(new List<CommissionDetailAPI.RequestWrapper>{body}));
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CommissionDetailAPI.updateCommissionDetail();
        Test.stopTest();

        List<CommissionDetailAPI.ResponseWrapper> response = (List<CommissionDetailAPI.ResponseWrapper>) JSON.deserialize(
            RestContext.response.responseBody.toString(), List<CommissionDetailAPI.ResponseWrapper>.class
        );
        System.assertEquals('Success', response[0].status, RestContext.response.responseBody.toString());
    }

    @isTest
    static void testRejectedAndInvalidRequests() {
        Commission_Detail__c cd = [SELECT Id FROM Commission_Detail__c LIMIT 1];
        CommissionDetailAPI.RequestWrapper rw1 = new CommissionDetailAPI.RequestWrapper();
        rw1.commissionDetailId = cd.Id;
        rw1.status = 'REJECTED';
        rw1.description = 'Test Rejection';
        rw1.ruleId = 'RULE-REJECTED-123';
        CommissionDetailAPI.RequestWrapper rw2 = new CommissionDetailAPI.RequestWrapper();
        rw2.commissionDetailId = null;
        CommissionDetailAPI.RequestWrapper rw3 = new CommissionDetailAPI.RequestWrapper();
        rw3.commissionDetailId = 'a00000000000000AAA';
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/syncCommissionDetail/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(JSON.serialize(new List<CommissionDetailAPI.RequestWrapper>{rw1, rw2, rw3}));
        RestContext.request = req;
        RestContext.response = new RestResponse();
        Test.startTest();
        CommissionDetailAPI.updateCommissionDetail();
        Test.stopTest();
        System.assertNotEquals(null, RestContext.response.responseBody);
        Commission_Detail__c updatedCd = [SELECT React_Rule_Id__c FROM Commission_Detail__c WHERE Id = :cd.Id];
        System.assertEquals('RULE-REJECTED-123', updatedCd.React_Rule_Id__c);
    }
    
    @isTest
    static void testEmptyAndMalformedRequests() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/syncCommissionDetail/';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('[]');
        RestContext.request = req;
        RestContext.response = new RestResponse();
        Test.startTest();
        CommissionDetailAPI.updateCommissionDetail();
        req.requestBody = Blob.valueOf('Invalid JSON Formatted String');
        CommissionDetailAPI.updateCommissionDetail();
        Test.stopTest();
        System.assertNotEquals(null, RestContext.response.responseBody);
    }
}
