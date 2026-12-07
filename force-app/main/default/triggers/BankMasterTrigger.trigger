/*
 * Class Name:  BankMasterTrigger
 * Author: Sujata.Moharana@dxfuturetech.com
 * Description: This trigger class is to update the Bank details on project object on the insertion of Bank master details only if the Account_Type__c == 'Escrow Account'.
 * Created Date: 15th Nov 2024
 * Last modified Date:
 * 
 * */
 
/********************************************************************************************************************************************************************************************************************************
* DATE              AUTHOR              VERSION             DESCRIPTION
* 6-JUN-2025        SAMANA DEVELOPER    1.1                 After Update Trigger Logic Added
*********************************************************************************************************************************************************************************************************************************/ 

trigger BankMasterTrigger on Bank_Master__c (after insert, after update) {
    if (Trigger.isAfter) {
        if(Trigger.isInsert || Trigger.isUpdate) { 
            BankMasterTriggerHandler.handleBankMasterInsert(Trigger.new, Trigger.newMap, Trigger.isInsert, Trigger.OldMap);
        }
    }
}