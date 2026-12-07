import { LightningElement, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import My_Resource from '@salesforce/resourceUrl/samana_logo';

export default class QuickAccountingLwc  extends NavigationMixin (LightningElement) {

    Quick_Accounting_Logo= My_Resource;
    @track linkList = [
        {
            'optionList' : [
                {"Name":"Invoice","apiName":"Invoice__c"},
                {"Name":"Receipts","apiName":"Receipt__c"},
                {"Name":"Credit Memo","apiName":"Credit_Memo__c"},
                {"Name":"Advances","apiName":"Advance__c"},
                {"Name":"Customer Unit","apiName":"Customer_Unit__c"}
            ],
            'linkHeader' : 'Account Receivable',
        }
    ];

    @track setupLink =[
        {
         "optionList":[{"Name":"GL Accounts","apiName":"GL_Account__c"}
                     ],
         "linkHeader" :"Configurations"
        }
     ];

     @track reportLink =[
        {
         "optionList":[{"Name":"Navigate To Report","apiName":"Report"}
                     ],
         "linkHeader" :"Reports"
        },
        {
            "optionList":[{"Name":"Navigate To Dashboard","apiName":"Dashboard"}
                        ],
            "linkHeader" :"Dashboards"
        }
        
     ];

    handleLinkClick(event){
        this.navigateToObjectPage(event.target.name);
    }

    navigateToObjectPage(objName){
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: objName,
                actionName: 'home'
            }
        }).then(generatedUrl => {
            window.open(generatedUrl);
        });
    }
}