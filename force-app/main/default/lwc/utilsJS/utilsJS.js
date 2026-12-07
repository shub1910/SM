import { LightningElement, api, track, wire } from 'lwc';
export default class utilsJS extends LightningElement {

    /** to show or remove any error or exception*/
    @api
    hndlErr(e, em, tp) {
        if (tp == 'ex') {/**checks for exception */
            return this.hndlEx(e, em);
        }
        if (e.target.value || tp == 'rme') {
            return this.rmErr(e);
        }
        if (em) {
            return this.stErr(e, em);
        }
    }
    /** removes field level error */
    @api
    rmErr(e) {
        e.target.setCustomValidity("");
        if (!e.target.className || !e.target.classList || !e.target.classList.contains('slds-hide') || (!e.target.classList.contains('pcklst') && !e.target.classList.contains('dtfld'))) {
            e.target.reportValidity();
            e.target.classList.remove("slds-has-error");

        }
    }
    /** shows field level error */
    @api
    stErr(e, em) {
        e.target.setCustomValidity(em);
        e.target.reportValidity();
    }
    /** to show or remove any exception */
    @api
    hndlEx(e, em) {
        if (em) {
            return stEx(e, em);
        }
        return rmEx(e);
    }
    /** displays exception on the component */
    @api
    stEx(e, em) {
        e.error = em;
    }
    /** removes exception on the component */
    @api
    rmEx(e) {
        e.error = undefined;
    }




    @api
    upFldVal(jsonVal, event) {
        var depfld = '';
        for (var i = 0; i < event.target.classList.length; i++) {
            if (event.target.classList[i].includes("param-")) {
                depfld += event.target.classList[i].replace("param-", "");
                break;
            }
        }
        if (depfld) {
            let obj = jsonVal['template'];
            let compCmps1 = obj.querySelectorAll('c-render-fields');
            compCmps1.forEach(compCmp1 => {
                let compCmps = compCmp1.getfields('dyna-updt');
                compCmps.forEach(compCmp => {
                    if (compCmp.name && compCmp.name == depfld) {
                        if (jsonVal['fldVal']) {
                            compCmp.value = this.xdam(jsonVal['fldVal'], 2);
                        } else {
                            compCmp.value = '';
                        }
                        var event = new Event('change');
                        compCmp.dispatchEvent(event);
                    }
                });
            });
        }
    }
 

    

    
    @api
    swftCodeVal(jsonVal, e) {
        let fldVal = jsonVal["fldVal"];
        if (fldVal) {
            if (fldVal.length > 11) {
                this.stErr(e, 'Swift code can not be more than 11 characters');
                return false;
            }
        }
        this.rmErr(e);
        return true;
    }
    @api
    postCodeVal(jsonVal, e) {
        let fldVal = jsonVal["fldVal"];
        let ctryVal = '';
        if (jsonVal["rq"].ctry)
            ctryVal = jsonVal["rq"].ctry;
        else if (jsonVal["rq"] && jsonVal["rq"].Country__r)
            ctryVal = jsonVal["rq"].Country__r.Name;
        let codlen = fldVal.length;
        let arrPost = this.getPostalLen();
        let filtArr = arrPost.filter(ele => {
            return ele.name.toLowerCase() == ctryVal.toLowerCase();
        })
        if (filtArr.length > 0) {
            if (filtArr[0].isnum && isNaN(fldVal)) {
                this.stErr(e, 'Only numbers are allowed');
                return false;
            }
            if (!filtArr[0].gapAllwd && fldVal.indexOf(' ') >= 0) {
                this.stErr(e, 'Whitespaces or gaps are not allowed');
                return false;
            }
            if (codlen < filtArr[0].min) {//return false;
                this.stErr(e, 'Maximum allowed postal code length should be ' + filtArr[0].min + ' digits');
                return false;
            } else if (codlen > filtArr[0].max) {
                this.stErr(e, 'Maximum allowed postal code length should be ' + filtArr[0].max + ' digits');
                return false;
            }
        }
        this.rmErr(e);
        return true;
    }
    @api getPostalLen() {
        return [{ "name": "Argentina", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Austria", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Australia", "max": 7, "min": 1, "isnum": true, "gapAllwd": false }, { "name": "Brazil", "max": 9, "min": 9, "isnum": false, "gapAllwd": true }, { "name": "Canada", "max": 9, "min": 9, "isnum": true, "gapAllwd": true }, { "name": "Chile", "max": 7, "min": 7, "isnum": true, "gapAllwd": false }, { "name": "China", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Costa Rica", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Cyprus", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Czech Republic", "max": 6, "min": 6, "isnum": true, "gapAllwd": true }, { "name": "Germany", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Denmark", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Algeria", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Spain", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Finland", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Faroe Islands", "max": 3, "min": 3, "isnum": true, "gapAllwd": false }, { "name": "France", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "United Kingdom", "max": 9, "min": 1, "isnum": false, "gapAllwd": true }, { "name": "Greece", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Croatia", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Hungary", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Indonesia", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Israel", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "India", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Iran", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Iceland", "max": 3, "min": 3, "isnum": true, "gapAllwd": false }, { "name": "Italy", "max": 3, "min": 3, "isnum": true, "gapAllwd": false }, { "name": "Japan", "max": 7, "min": 7, "isnum": true, "gapAllwd": false }, { "name": "North Korea", "max": 7, "min": 7, "isnum": false, "gapAllwd": true }, { "name": "South Korea", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Kuwait", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Kazakhstan", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Liechtenstein", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Lesotho", "max": 3, "min": 3, "isnum": true, "gapAllwd": false }, { "name": "Luxembourg", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Monaco", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Mexico", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Malaysia", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Norway", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Nepal", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "New Zealand", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Philippines", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Poland", "max": 6, "min": 6, "isnum": true, "gapAllwd": true }, { "name": "Portugal", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Romania", "max": 7, "min": 7, "isnum": true, "gapAllwd": false }, { "name": "Russian Fed.", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Saudi Arabia", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Sweden", "max": 6, "min": 6, "isnum": true, "gapAllwd": true }, { "name": "Singapore", "max": 6, "min": 6, "isnum": true, "gapAllwd": false }, { "name": "Slovenia", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Slovakia", "max": 6, "min": 6, "isnum": true, "gapAllwd": true }, { "name": "Thailand", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Tunisia", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Turkey", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "Taiwan", "max": 3, "min": 3, "isnum": true, "gapAllwd": false }, { "name": "Ukraine", "max": 55, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "USA", "max": 10, "min": 10, "isnum": true, "gapAllwd": true }, { "name": "United States of America", "max": 10, "min": 10, "isnum": true, "gapAllwd": true }, { "name": "Venezuela", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }, { "name": "Vietnam", "max": 5, "min": 5, "isnum": true, "gapAllwd": false }, { "name": "South Africa", "max": 4, "min": 4, "isnum": true, "gapAllwd": false }];
    }
  
  
  
    @api
    copyVal(jsonVal, event) {
        if (jsonVal["isBk"] && jsonVal["isBk"] == "true") {
            this.copyValBK(jsonVal, event);
        } else {
            this.copyValP(jsonVal, event);
        }
    }
    @api
    copyValBK(jsonVal, event) {
        let obj = jsonVal['template'];
        let fldApiName = event.target.name;
        let renderFields = obj.querySelectorAll('c-render-fields');
        let clsName = "cntrpcl-" + fldApiName;
        renderFields.forEach(renderField => {
            let dynapicklists = renderField.getAllComps('c-dyna-pick-list-values');
            dynapicklists.forEach(picklist => {
                let compCmps = picklist.getfields(clsName);
                compCmps.forEach(compCmp => {
                    if (compCmp.name && compCmp.name == fldApiName) {
                        if (jsonVal['fldVal']) {
                            compCmp.value = jsonVal['fldVal'];
                        } else {
                            compCmp.value = '';
                        }
                        var ev = new Event('change');
                        compCmp.dispatchEvent(ev);
                    }
                });
            });
        });
    }
    @api
    copyValP(jsonVal, event) {
        let obj = jsonVal['template'];
        let fldApiName = event.target.name;
        let renderFields = obj.querySelectorAll('c-dyna-pick-list-values');
        let clsName = "cntrpcl-" + fldApiName;
        renderFields.forEach(renderField => {
            let compCmps = renderField.getfields(clsName);
            compCmps.forEach(compCmp => {
                if (compCmp.name && compCmp.name == fldApiName) {
                    if (jsonVal['fldVal']) {
                        compCmp.value = jsonVal['fldVal'];
                    } else {
                        compCmp.value = '';
                    }
                    var ev = new Event('change');
                    compCmp.dispatchEvent(ev);
                }
            });
        });
    }


    @api
    chkLength(jsonVal, e) {
        var maxLimit = jsonVal['prm'] ? parseInt(jsonVal['prm']) : 500;



        if (e.target.value) {
            let fldValue = e.target.value;


            if (fldValue.length > maxLimit) {

                this.stErr(e, 'Value should not be more than ' + maxLimit + ' characters');
                return false;
            }
        }

        this.rmErr(e, '');
        return true;
    }



    @api
    formatEID(jsonVal, e) {
        let input =  jsonVal['fldVal'];
        // Remove all non-numeric characters
        let cleaned = input.replace(/\D/g, '');

        // Define the desired pattern (3-4-7-1)
        let pattern = [3, 4, 7, 1];

        let formatted = '';
        let index = 0;

        for (let i = 0; i < pattern.length; i++) {
            if (index + pattern[i] <= cleaned.length) {
                formatted += cleaned.substring(index, index + pattern[i]);
                index += pattern[i];
                if (i < pattern.length - 1) {
                    formatted += '-';
                }
            }
        }

        return formatted;
    }
    /*check UAE Mobile number format*/
    @api
    isUAEMob(jsonVal, e) {
        var mob = jsonVal['fldVal'];
        if (mob == true || mob == '') {
            this.rmErr(e, '');
            return true;
        }
        var regex = /^(?:\+971|00971|971|0)(?:2|3|4|6|7|9|50|51|52|54|55|56|57|58)[0-9]{7}$/;
        if (!regex.test(mob)) {
            this.stErr(e, ' Please enter a valid UAE mobile number');
            return false;
        } else {
            this.rmErr(e, '');
            return true;
        }
    }
    @api
    isMob(jsonVal, e) {
        var mob = jsonVal['fldVal'];
        if (mob == true || mob == '') {
            this.rmErr(e, '');
            return true;
        }
        var regex = /^\d{10}$/;
        if (!regex.test(mob)) {
            this.stErr(e, ' Please enter a valid mobile number');
            return false;
        } else {
            this.rmErr(e, '');
            return true;
        }
    }

    @api
    isMobLoc(jsonVal, e) {
        var mob = jsonVal['fldVal'];
        if (mob == true || mob == '') {
            this.rmErr(e, '');
            return true;
        }
        var regex = /^[1-9]\d{7,14}$/;
        if (!regex.test(mob)) {
            this.stErr(e, ' Please enter a valid mobile number');
            return false;
        } else {
            this.rmErr(e, '');
            return true;
        }
    }
    
    @api
    isVal(jsonVal, e) {
        var value = jsonVal['fldVal'];
        var totval = jsonVal['prm'] ? parseInt(jsonVal['prm']) : 0;

        if (value <= totval) {
            this.rmErr(e, '');
            return true;
        } else {
            this.stErr(e, 'Please enter a value within ' + totval + '');
            return false;
        }
    }



    @api
    checkFinYear(jsonVal, e) {
        var selDate = jsonVal['fldVal'];
        let isValid = Date.parse(selDate);
        if (!isValid)
            return false;
        else {
            var selDay = new Date(selDate);
            if (selDay.getDate() == 1) {
                this.rmErr(e, '');
                return true;
            }
            this.stErr(e, 'You could only select the first day of a month as the start of the financial year');
            return false;
        }
    }
    /*Add months to date*/
    @api
    xdam(val, m) {
        var v = this.xs2d(val);
        v.setMonth(v.getMonth() + parseInt(m));
        v.setDate(v.getDate() - 1);
        return this.xd2s(v);
    }
    @api
    xdamExact(val, m) {
        var v = this.xs2d(val);
        v.setMonth(v.getMonth() + parseInt(m));
        v.setDate(v.getDate());
        return this.xd2s(v);
    }
    @api
    ckPdt(val, e, dt, msg) {
        if (!msg) {
            msg = ' this date cannot be a past date';
        }
        if (!dt) {
            dt = new Date();
            dt = dt.setHours(0, 0, 0, 0);
        } else {
            dt = this.xs2d(dt);
        }
        if (val != null && val != void 0 && val.length > 1) {
            var tempIsDt = this.xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt < dt) {
                this.stErr(e, msg);
                e.target.classList.add("slds-has-error");
                return false;
            } else { }
        }
        this.rmErr(e);
        e.target.classList.remove("slds-has-error");
        return true;
    }
    /** checks for po box expiry date, should be past date but within same year */
    @api
    ckPdtWY(val, e, dt, msg) {
        if (!msg) {
            msg = ' Date should be of this year or not greater than today';
        }
        if (!dt) {
            dt = new Date();
            dt.setHours(0, 0, 0, 0);
        } else {
            dt = this.xs2d(dt);
        }
        if (val != null && val != void 0 && val.length > 1) {
            var tempIsDt = this.xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt > dt || newIsDt.getFullYear() != dt.getFullYear()) {
                this.stErr(e, msg);
                e.target.classList.add("slds-has-error");
                return false;
            } else { }
        }
        this.hndlErr(e, '');
        e.target.classList.remove("slds-has-error");
        return true;
    }
    @api
    ckPdtBK(val, e) {
        if (val != null && val != void 0 && val.length > 1) {
            var today = new Date();
            var tempIsDt = xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt < today) {
                this.stErr(e, ' this date cannot be a past date');
                return false;
            } else { }
        }
        this.rmErr(e);
        return true;
    }
    @api
    ckFdt(val, e) {
        if (val != null && val != void 0 && val.length > 1) {
            var today = new Date();
            var tempIsDt = this.xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt > today) {
                this.stErr(e, ' this date cannot be a future date');
                e.target.classList.add("slds-has-error");
                return false;
            }
        }
        this.hndlErr(e, '');
        e.target.classList.remove("slds-has-error");
        return true;
    }
    /** 
        * checks for conditinal dates 
       */
    @api
    dtCC(jsonVal, e) {
        var val = jsonVal['fldVal'];
        var noofDys = jsonVal['prm'] ? parseInt(jsonVal['prm']) : 0;
        if (val != null && val != void 0 && val.length > 1) {
            var today = this.xd2s(new Date());
            var tempIsDt = this.xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt < this.xs2d(this.xdad(today, noofDys))) {
                e.target.setCustomValidity(jsonVal["event"].target.label + ' should not be within next ' + noofDys + ' days');
                e.target.reportValidity();
                return false;
            }
        }
        this.hndlErr(e, '', 'rme');
        return true;
    }
    @api
    valExpDt(jsonVal, e) {
        var rq = jsonVal["rq"];
        if (!rq) {
            return true;
        }
        var prm = jsonVal['prm'];
        var fldLbl = jsonVal["event"].target.label;
        var relLbl = 'Date Of Issue ';
        if (fldLbl.includes(' End')) {
            relLbl = fldLbl.replace(' End', ' Start ');
        } else if (fldLbl.includes(' Expiry')) {
            relLbl = fldLbl.replace(' Expiry', ' Issue');
        }
        return this.ckPdt(jsonVal['fldVal'], e, rq[prm], fldLbl + ' should be greater than ' + relLbl);
    }
    @api
    chkEIdFormat(jsonVal, e) {
        var Emirates_Id = jsonVal["event"].target.value;
        if (!this.oAlphaNumHip(jsonVal, e)) {
            return false;
        }
        Emirates_Id = Emirates_Id.replace(/\s+/g, '').replace(/[^0-9]/gi, '');
        var eIdF = Emirates_Id.replaceAll('-', '');
        if (eIdF && (eIdF.length != 15 || eIdF.length > 18)) {
            this.stErr(e, ' Enter valid Emirates ID Number, 784-xxxx-xxxxxxx-x');
            return false;
        } else {
            e.target.value = this.EID_format(eIdF);
            this.rmErr(e, '');
            return true;
        }
    }
    @api
    EID_format(eid) {
        var v = eid.replace(/\s+/g, '').replace(/[^0-9]/gi, '');
        var matches = v.match(/^(\d{3})(\d{4})(\d{7})(\d{1})$/);
        if (matches) {
            return matches[1] + '-' + matches[2] + '-' + matches[3] + '-' + matches[4];
        }
    }
    @api
    ckPsExp(jsonVal, e) {
        var m = 6;
        if (jsonVal["prm"]) {
            m = jsonVal["prm"];
        }
        var val = jsonVal['fldVal'];
        if (val != null && val != void 0 && val.length > 1) {
            var today = this.xd2s(new Date());
            var tempIsDt = this.xs2d(val);
            var newIsDt = tempIsDt;
            if (newIsDt < this.xs2d(this.xdam(today, m))) {
                this.stErr(e, ' Passport Expiry date cannot be within next ' + m + ' months');
                e.target.classList.add("slds-has-error");
                return false;
            }
        }
        this.rmErr(e, '');
        e.target.classList.remove("slds-has-error");
        return true;
    }
    @api
    xd2s(d) {
        var f = "yyyy-MM-dd";
        var dP = d.getDate(); var mP = d.getMonth() + 1; var yP = d.getFullYear();
        if (f == "d.M.y") {
            return "" + dP + "." + mP + "." + yP;
        }
        if (f == "d.M.yyyy") {
            return "" + dP + "." + mP + "." + this.xspd(yP, 4, "0");
        }
        if (f == "d.MM.yyyy") {
            return "" + dP + "." + this.xspd(mP, 2, "0") + "." + this.xspd(yP, 4, "0");
        }
        if (f == "d/M/yyyy") {
            return "" + dP + "/" + mP + "/" + this.xspd(yP, 4, "0");
        }
        if (f == "d/MM/yyyy") {
            return "" + dP + "/" + this.xspd(mP, 2, "0") + "/" + this.xspd(yP, 4, "0");
        }
        if (f == "dd.MM.yyyy") {
            return "" + this.xspd(dP, 2, "0") + "." + this.xspd(mP, 2, "0") + "." + this.xspd(yP, 4, "0");
        }
        if (f == "dd/MM/yyyy") {
            return "" + this.xspd(dP, 2, "0") + "/" + this.xspd(mP, 2, "0") + "/" + this.xspd(yP, 4, "0");
        }
        if (f == "dd-MM-yyyy") {
            return "" + this.xspd(dP, 2, "0") + "-" + this.xspd(mP, 2, "0") + "-" + this.xspd(yP, 4, "0");
        }
        if (f == "d-M-yyyy") {
            return "" + dP + "-" + mP + "-" + this.xspd(yP, 4, "0");
        }
        if (f == "M/d/yyyy") {
            return "" + dP + "/" + mP + "/" + this.xspd(yP, 4, "0");
        }
        if (f == "MM-dd-yyyy") {
            return "" + this.xspd(mP, 2, "0") + "-" + this.xspd(dP, 2, "0") + "-" + this.xspd(yP, 4, "0");
        }
        if (f == "yyyy. M. d") {
            return "" + this.xspd(yP, 4, "0") + "." + mP + "." + dP;
        }
        if (f == "yyyy.d.M") {
            return "" + this.xspd(yP, 4, "0") + "." + dP + "." + mP;
        }
        if (f == "yyyy.M.d") {
            return "" + this.xspd(yP, 4, "0") + "." + mP + "." + dP;
        }
        if (f == "yyyy.MM.dd") {
            return "" + this.xspd(yP, 4, "0") + "." + this.xspd(mP, 2, "0") + "." + this.xspd(dP, 2, "0");
        }
        if (f == "yyyy/M/d") {
            return "" + this.xspd(yP, 4, "0") + "/" + mP + "/" + dP;
        }
        if (f == "yyyy/MM/dd") {
            return "" + this.xspd(yP, 4, "0") + "/" + this.xspd(mP, 2, "0") + "/" + this.xspd(dP, 2, "0");
        }
        if (f == "yyyy-M-d") {
            return "" + xspd(yP, 4, "0") + "-" + mP + "-" + dP;
        }
        if (f == "yyyy-MM-dd") {
            return "" + this.xspd(yP, 4, "0") + "-" + this.xspd(mP, 2, "0") + "-" + this.xspd(dP, 2, "0");
        }
        return d.toString();
    }
    @api
    xs2d(s) {
        var f = "yyyy-MM-dd";;
        var yI = 2; var mI = 1; var dI = 0; var sc = "";
        if (f == "d.M.y") {
            sc = "."; dI = 0; mI = 1; yI = 2;
        } else if (f == "d.M.yyyy") {
            sc = "."; dI = 0; mI = 1; yI = 2;
        } else if (f == "d.MM.yyyy") {
            sc = "."; dI = 0; mI = 1; yI = 2;
        } else if (f == "d/M/yyyy") {
            sc = "/"; dI = 0; mI = 1; yI = 2;
        } else if (f == "d/MM/yyyy") {
            sc = "/"; dI = 0; mI = 1; yI = 2;
        } else if (f == "dd.MM.yyyy") {
            sc = "."; dI = 0; mI = 1; yI = 2;
        } else if (f == "dd/MM/yyyy") {
            sc = "/"; dI = 0; mI = 1; yI = 2;
        } else if (f == "dd-MM-yyyy") {
            sc = "-"; dI = 0; mI = 1; yI = 2;
        } else if (f == "d-M-yyyy") {
            sc = "-"; dI = 0; mI = 1; yI = 2;
        } else if (f == "M/d/yyyy") {
            sc = "/"; mI = 0; dI = 1; yI = 2;
        } else if (f == "MM-dd-yyyy") {
            sc = "-"; mI = 0; dI = 1; yI = 2;
        } else if (f == "yyyy. M. d") {
            sc = "."; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy.d.M") {
            sc = "."; yI = 0; dI = 1; mI = 2;
        } else if (f == "yyyy.M.d") {
            sc = "."; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy.MM.dd") {
            sc = "."; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy/M/d") {
            sc = "/"; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy/MM/dd") {
            sc = "/"; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy-M-d") {
            sc = "-"; yI = 0; mI = 1; dI = 2;
        } else if (f == "yyyy-MM-dd") {
            sc = "-"; yI = 0; mI = 1; dI = 2;
        }
        var ps = s.split(sc);
        return new Date(ps[yI], ps[mI] - 1, ps[dI]);
    }
    @api
    xspd(n, l, c) {
        var s = l - n.toString().length + 1;
        return s > 0 ? (new Array(s)).join(c) + n : n;
    }
    @api
    getCode(mtd) {
        // debugger;
        var jsonMethods = this.getCompRegJSON();
        for (var i = 0; i < jsonMethods.settings.length; i++) {
            if (mtd === jsonMethods.settings[i].m) {
                return jsonMethods.settings[i].c;
            }
        }
        return "console.log('method not found  ') ";
    }
    @api
    exeCode(mtd, eventVal) {

        let prm = '';
        if (mtd.includes('#')) {
            let mNp = mtd.split('#');
            mtd = mNp[0];
            prm = mNp[1];

        }
        var code = this.getCode(mtd);
        eventVal['obj'] = this;
        eventVal['prm'] = prm;
        if (code) {
            return Function("eventVal", code)(eventVal);
        }
    }
    @api
    getRule(condition, req) {
        if (condition) {
            return Function("req", condition)(req);
        }
    }

        @api
    notLessZero(jsonVal, e) {
        if (e.target.value) {
            const value = Number(jsonVal['fldVal']);

            // Reject if value is zero or negative
            if (value <= 0) {
                this.stErr(e, 'Value should be greater than zero');
                e.target.classList.add("slds-has-error");
                return false;
            }
        }

        this.rmErr(e, '');
        return true;
    }



    /*allows only digits */
    @api
    oDigits(jsonVal, e, char) {

        if (e.target.value) {
            var rgEx = /^\d+$/;
            var val = jsonVal['fldVal'];
            if (char) {
                val = val.replaceAll(char, '');
            }
            if (!rgEx.test(val)) {
                this.stErr(e, 'Invalid format: Only digits are allowed. Spaces and special characters are not permitted');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*allows only alphabets */
    @api
    oAlpha(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[A-Za-z]+$/;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, only alphabets are allowed');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*allows only alphabets with Spaces*/
    @api
    oAlphaSpc(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[A-Za-z\s]+$/;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, only alphabets are allowed');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*allows only alphabets */
    @api
    oAlphaNum(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[a-z0-9 ]+$/i;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, special characters not allowed');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*allows only alphabets and hiphen*/
    @api
    oAlphaNumHip(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[a-z0-9-]+$/i;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, special characters not allowed');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*Restricts if user enters only all special characters and numbers or all special characters  or all Numbers
      allows mix of special chars,numbers and chars*/
    @api
    rSpNumb(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[\W\d]+$|^[\W]+$|^\d+$/;
            if (rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, Enter valid data.');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    @api
    chkEmail(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, Enter valid email.');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    //check if string contains only special chars and restrict
    @api
    oSpChars(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[^\w\s\d]+$/
            if (rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Invalid format, Enter valid data.');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    /*allows only arabic letters */
    @api
    oArb(jsonVal, e) {
        if (e.target.value) {
            var rgEx = /^[\u0600-\u06FF\s\d\u0660-\u0669\u06F0-\u06F9\-\_\.\@\#\$\%\&\*\+\=\,\:\;\!\?\(\)\[\]\{\}\^\|\~\`\/\\\u00A0-\u00FF]*$/;
            if (!rgEx.test(jsonVal['fldVal'])) {
                this.stErr(e, ' Please enter only arabic charaters.');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
  

        @api
    chkAge(jsonVal, e) {
        var val = jsonVal['fldVal'];
        var ageLimit = jsonVal['prm'] ? parseInt(jsonVal['prm']) : 18; // Default to 18 if not provided

        if (val != null && val !== undefined && val.length > 1) {
            var today = this.xd2s(new Date());
            var inputDate = this.xs2d(val);
            var limitDate = this.xs2d(this.xdam(today, (-12) * ageLimit)); // Subtract months from today

            // Fail validation if inputDate is after or equal to limitDate (i.e., person is younger than ageLimit)
            if (inputDate >= limitDate) {
                e.target.setCustomValidity('Age should be greater than or equal to ' + ageLimit + ' years');
                e.target.reportValidity();
                e.target.classList.add("slds-has-error");
                return false;
            }
        }

        this.hndlErr(e, '', 'rme');
        e.target.classList.remove("slds-has-error");
        return true;
    }



    @api
    getDiffInDays(fromDt, toDt) {
        if (!fromDt || !toDt) {
            return 0;
        }
        var from = this.xs2d(this.xd2s(fromDt));
        var to = this.xs2d(toDt);
        return ((from - to) / (1000 * 60 * 60 * 24));
    }
    @api
    isVlidMobLen(jsonVal, e) {

        if (jsonVal['fldVal'].length > 0 && jsonVal.rq) {
            let arr = this.getCountryCodes();
            let ctryCode = jsonVal.rq.MobileCountryCode__c ?? jsonVal.rq.AdminMobileCountryCode__c ?? jsonVal.rq.SignatoryCountryCode__c;
            if (ctryCode == 'UAE (+971)') {
                let mob = '+971' + jsonVal['fldVal'];
                var regex = /^(?:\+971|00971|971|0)(?:2|3|4|6|7|9|50|51|52|54|55|56|57|58)[0-9]{7}$/;
                if (!regex.test(mob)) {
                    this.stErr(e, ' Please enter a valid UAE mobile number');
                    return false;
                }
            }
            let ctry = arr.find(ele => ele.dial_code == ctryCode);
            if (ctry && ctry.len != jsonVal['fldVal'].length) {
                e.target.setCustomValidity('Enter a valid Mobile number');
                e.target.reportValidity();
                e.target.classList.add("slds-has-error");
                return false;
            }
        }
        this.hndlErr(e, '', 'rme');
        e.target.classList.remove("slds-has-error");
        return true;
    }
    @api
    getCountryCodes() {
        return [{ "name": "Aruba", "dial_code": "ABW(+297)", "code": "ABW(+297)", "len": 7 }, { "name": "Afghanistan", "dial_code": "AFG(+93)", "code": "AFG(+93)", "len": 9 }, { "name": "Angola", "dial_code": "AGO(+244)", "code": "AGO(+244)", "len": 9 }, { "name": "Albania", "dial_code": "ALB(+355)", "code": "ALB(+355)", "len": 9 }, { "name": "Andorra", "dial_code": "AND(+376)", "code": "AND(+376)", "len": 6 }, { "name": "Netherlands Antilles", "dial_code": "ANT(+599)", "code": "ANT(+599)", "len": 7 }, { "name": "Argentina", "dial_code": "ARG(+54)", "code": "ARG(+54)", "len": 10 }, { "name": "Armenia", "dial_code": "ARM(+374)", "code": "ARM(+374)", "len": 8 }, { "name": "Antarctica", "dial_code": "ATA(+672)", "code": "ATA(+672)", "len": 6 }, { "name": "Australia", "dial_code": "AUS(+61)", "code": "AUS(+61)", "len": 9 }, { "name": "Austria", "dial_code": "AUT(+43)", "code": "AUT(+43)", "len": 10 }, { "name": "Azerbaijan", "dial_code": "AZE(+994)", "code": "AZE(+994)", "len": 9 }, { "name": "Burundi", "dial_code": "BDI(+257)", "code": "BDI(+257)", "len": 8 }, { "name": "Belgium", "dial_code": "BEL(+32)", "code": "BEL(+32)", "len": 9 }, { "name": "Benin", "dial_code": "BEN(+229)", "code": "BEN(+229)", "len": 8 }, { "name": "Burkina Faso", "dial_code": "BFA(+226)", "code": "BFA(+226)", "len": 8 }, { "name": "Bangladesh", "dial_code": "BGD(+880)", "code": "BGD(+880)", "len": 10 }, { "name": "Bulgaria", "dial_code": "BGR(+359)", "code": "BGR(+359)", "len": 9 }, { "name": "Bahrain", "dial_code": "BHR(+973)", "code": "BHR(+973)", "len": 8 }, { "name": "Bosnia and Herzegovina", "dial_code": "BIH(+387)", "code": "BIH(+387)", "len": 8 }, { "name": "Saint Barthélemy", "dial_code": "BLM(+590)", "code": "BLM(+590)", "len": 9 }, { "name": "Belarus", "dial_code": "BLR(+375)", "code": "BLR(+375)", "len": 9 }, { "name": "Belize", "dial_code": "BLZ(+501)", "code": "BLZ(+501)", "len": 7 }, { "name": "Bolivia", "dial_code": "BOL(+591)", "code": "BOL(+591)", "len": 8 }, { "name": "Brazil", "dial_code": "BRA(+55)", "code": "BRA(+55)", "len": 11 }, { "name": "Brunei Darussalam", "dial_code": "BRN(+673)", "code": "BRN(+673)", "len": 7 }, { "name": "Bhutan", "dial_code": "BTN(+975)", "code": "BTN(+975)", "len": 8 }, { "name": "Botswana", "dial_code": "BWA(+267)", "code": "BWA(+267)", "len": 8 }, { "name": "Central African Republic", "dial_code": "CAF(+236)", "code": "CAF(+236)", "len": 8 }, { "name": "Canada", "dial_code": "CAN(+1)", "code": "CAN(+1)", "len": 10 }, { "name": "Cocos (Keeling) Islands", "dial_code": "CCK(+61)", "code": "CCK(+61)", "len": 9 }, { "name": "Switzerland", "dial_code": "CHE(+41)", "code": "CHE(+41)", "len": 9 }, { "name": "Chile", "dial_code": "CHL(+56)", "code": "CHL(+56)", "len": 9 }, { "name": "China", "dial_code": "CHN(+86)", "code": "CHN(+86)", "len": 11 }, { "name": "Côte d'Ivoire", "dial_code": "CIV(+225)", "code": "CIV(+225)", "len": 8 }, { "name": "Cameroon", "dial_code": "CMR(+237)", "code": "CMR(+237)", "len": 9 }, { "name": "Congo, the Democratic Republic of the", "dial_code": "COD(+243)", "code": "COD(+243)", "len": 9 }, { "name": "Congo", "dial_code": "COG(+242)", "code": "COG(+242)", "len": 9 }, { "name": "Cook Islands", "dial_code": "COK(+682)", "code": "COK(+682)", "len": 5 }, { "name": "Colombia", "dial_code": "COL(+57)", "code": "COL(+57)", "len": 10 }, { "name": "Comoros", "dial_code": "COM(+269)", "code": "COM(+269)", "len": 7 }, { "name": "Cape Verde", "dial_code": "CPV(+238)", "code": "CPV(+238)", "len": 7 }, { "name": "Costa Rica", "dial_code": "CRI(+506)", "code": "CRI(+506)", "len": 8 }, { "name": "Cuba", "dial_code": "CUB(+53)", "code": "CUB(+53)", "len": 8 }, { "name": "Curaçao", "dial_code": "CUW(+599)", "code": "CUW(+599)", "len": 7 }, { "name": "Christmas Island", "dial_code": "CXR(+61)", "code": "CXR(+61)", "len": 9 }, { "name": "Cyprus", "dial_code": "CYP(+357)", "code": "CYP(+357)", "len": 8 }, { "name": "Czech Republic", "dial_code": "CZE(+420)", "code": "CZE(+420)", "len": 9 }, { "name": "Germany", "dial_code": "DEU(+49)", "code": "DEU(+49)", "len": 10 }, { "name": "Djibouti", "dial_code": "DJI(+253)", "code": "DJI(+253)", "len": 8 }, { "name": "Denmark", "dial_code": "DNK(+45)", "code": "DNK(+45)", "len": 8 }, { "name": "Algeria", "dial_code": "DZA(+213)", "code": "DZA(+213)", "len": 9 }, { "name": "Ecuador", "dial_code": "ECU(+593)", "code": "ECU(+593)", "len": 9 }, { "name": "Egypt", "dial_code": "EGY(+20)", "code": "EGY(+20)", "len": 10 }, { "name": "Eritrea", "dial_code": "ERI(+291)", "code": "ERI(+291)", "len": 7 }, { "name": "Western Sahara", "dial_code": "ESH(+212)", "code": "ESH(+212)", "len": 9 }, { "name": "Spain", "dial_code": "ESP(+34)", "code": "ESP(+34)", "len": 9 }, { "name": "Estonia", "dial_code": "EST(+372)", "code": "EST(+372)", "len": 7 }, { "name": "Ethiopia", "dial_code": "ETH(+251)", "code": "ETH(+251)", "len": 9 }, { "name": "Finland", "dial_code": "FIN(+358)", "code": "FIN(+358)", "len": 10 }, { "name": "Fiji", "dial_code": "FJI(+679)", "code": "FJI(+679)", "len": 7 }, { "name": "Falkland Islands (Malvinas)", "dial_code": "FLK(+500)", "code": "FLK(+500)", "len": 5 }, { "name": "France", "dial_code": "FRA(+33)", "code": "FRA(+33)", "len": 9 }, { "name": "Faroe Islands", "dial_code": "FRO(+298)", "code": "FRO(+298)", "len": 6 }, { "name": "Micronesia, Federated States of", "dial_code": "FSM(+691)", "code": "FSM(+691)", "len": 7 }, { "name": "Gabon", "dial_code": "GAB(+241)", "code": "GAB(+241)", "len": 8 }, { "name": "United Kingdom", "dial_code": "GBR(+44)", "code": "GBR(+44)", "len": 10 }, { "name": "Georgia", "dial_code": "GEO(+995)", "code": "GEO(+995)", "len": 9 }, { "name": "Ghana", "dial_code": "GHA(+233)", "code": "GHA(+233)", "len": 9 }, { "name": "Gibraltar", "dial_code": "GIB(+350)", "code": "GIB(+350)", "len": 8 }, { "name": "Guinea", "dial_code": "GIN(+224)", "code": "GIN(+224)", "len": 9 }, { "name": "Gambia", "dial_code": "GMB(+220)", "code": "GMB(+220)", "len": 7 }, { "name": "Guinea-Bissau", "dial_code": "GNB(+245)", "code": "GNB(+245)", "len": 7 }, { "name": "Equatorial Guinea", "dial_code": "GNQ(+240)", "code": "GNQ(+240)", "len": 9 }, { "name": "Greece", "dial_code": "GRC(+30)", "code": "GRC(+30)", "len": 10 }, { "name": "Greenland", "dial_code": "GRL(+299)", "code": "GRL(+299)", "len": 6 }, { "name": "Guatemala", "dial_code": "GTM(+502)", "code": "GTM(+502)", "len": 8 }, { "name": "Guyana", "dial_code": "GUY(+592)", "code": "GUY(+592)", "len": 7 }, { "name": "Hong Kong", "dial_code": "HKG(+852)", "code": "HKG(+852)", "len": 8 }, { "name": "Honduras", "dial_code": "HND(+504)", "code": "HND(+504)", "len": 8 }, { "name": "Croatia", "dial_code": "HRV(+385)", "code": "HRV(+385)", "len": 9 }, { "name": "Haiti", "dial_code": "HTI(+509)", "code": "HTI(+509)", "len": 8 }, { "name": "Hungary", "dial_code": "HUN(+36)", "code": "HUN(+36)", "len": 9 }, { "name": "Indonesia", "dial_code": "IDN(+62)", "code": "IDN(+62)", "len": 10 }, { "name": "India", "dial_code": "IND(+91)", "code": "IND(+91)", "len": 10 }, { "name": "British Indian Ocean Territory", "dial_code": "IOT(+246)", "code": "IOT(+246)", "len": 7 }, { "name": "Ireland", "dial_code": "IRL(+353)", "code": "IRL(+353)", "len": 9 }, { "name": "Iran, Islamic Republic of", "dial_code": "IRN(+98)", "code": "IRN(+98)", "len": 10 }, { "name": "Iraq", "dial_code": "IRQ(+964)", "code": "IRQ(+964)", "len": 10 }, { "name": "Iceland", "dial_code": "ISL(+354)", "code": "ISL(+354)", "len": 7 }, { "name": "Israel", "dial_code": "ISR(+972)", "code": "ISR(+972)", "len": 9 }, { "name": "Italy", "dial_code": "ITA(+39)", "code": "ITA(+39)", "len": 10 }, { "name": "Jordan", "dial_code": "JOR(+962)", "code": "JOR(+962)", "len": 9 }, { "name": "Japan", "dial_code": "JPN(+81)", "code": "JPN(+81)", "len": 10 }, { "name": "Kazakhstan", "dial_code": "KAZ(+7)", "code": "KAZ(+7)", "len": 10 }, { "name": "Kenya", "dial_code": "KEN(+254)", "code": "KEN(+254)", "len": 9 }, { "name": "Kyrgyzstan", "dial_code": "KGZ(+996)", "code": "KGZ(+996)", "len": 9 }, { "name": "Cambodia", "dial_code": "KHM(+855)", "code": "KHM(+855)", "len": 9 }, { "name": "Kiribati", "dial_code": "KIR(+686)", "code": "KIR(+686)", "len": 5 }, { "name": "Korea, Republic of", "dial_code": "KOR(+82)", "code": "KOR(+82)", "len": 9 }, { "name": "Kuwait", "dial_code": "KWT(+965)", "code": "KWT(+965)", "len": 8 }, { "name": "Lao People's Democratic Republic", "dial_code": "LAO(+856)", "code": "LAO(+856)", "len": 10 }, { "name": "Lebanon", "dial_code": "LBN(+961)", "code": "LBN(+961)", "len": 8 }, { "name": "Liberia", "dial_code": "LBR(+231)", "code": "LBR(+231)", "len": 7 }, { "name": "Libyan Arab Jamahiriya", "dial_code": "LBY(+218)", "code": "LBY(+218)", "len": 9 }, { "name": "Liechtenstein", "dial_code": "LIE(+423)", "code": "LIE(+423)", "len": 7 }, { "name": "Sri Lanka", "dial_code": "LKA(+94)", "code": "LKA(+94)", "len": 9 }, { "name": "Lesotho", "dial_code": "LSO(+266)", "code": "LSO(+266)", "len": 8 }, { "name": "Lithuania", "dial_code": "LTU(+370)", "code": "LTU(+370)", "len": 8 }, { "name": "Luxembourg", "dial_code": "LUX(+352)", "code": "LUX(+352)", "len": 9 }, { "name": "Latvia", "dial_code": "LVA(+371)", "code": "LVA(+371)", "len": 8 }, { "name": "Macao", "dial_code": "MAC(+853)", "code": "MAC(+853)", "len": 8 }, { "name": "Saint Martin (French part)", "dial_code": "MAF(+590)", "code": "MAF(+590)", "len": 9 }, { "name": "Morocco", "dial_code": "MAR(+212)", "code": "MAR(+212)", "len": 9 }, { "name": "Monaco", "dial_code": "MCO(+377)", "code": "MCO(+377)", "len": 8 }, { "name": "Moldova, Republic of", "dial_code": "MDA(+373)", "code": "MDA(+373)", "len": 8 }, { "name": "Madagascar", "dial_code": "MDG(+261)", "code": "MDG(+261)", "len": 9 }, { "name": "Maldives", "dial_code": "MDV(+960)", "code": "MDV(+960)", "len": 7 }, { "name": "Mexico", "dial_code": "MEX(+52)", "code": "MEX(+52)", "len": 10 }, { "name": "Marshall Islands", "dial_code": "MHL(+692)", "code": "MHL(+692)", "len": 7 }, { "name": "Macedonia, the Former Yugoslav Republic of", "dial_code": "MKD(+389)", "code": "MKD(+389)", "len": 8 }, { "name": "Mali", "dial_code": "MLI(+223)", "code": "MLI(+223)", "len": 8 }, { "name": "Malta", "dial_code": "MLT(+356)", "code": "MLT(+356)", "len": 8 }, { "name": "Myanmar", "dial_code": "MMR(+95)", "code": "MMR(+95)", "len": 9 }, { "name": "Montenegro", "dial_code": "MNE(+382)", "code": "MNE(+382)", "len": 8 }, { "name": "Mongolia", "dial_code": "MNG(+976)", "code": "MNG(+976)", "len": 8 }, { "name": "Mozambique", "dial_code": "MOZ(+258)", "code": "MOZ(+258)", "len": 9 }, { "name": "Mauritania", "dial_code": "MRT(+222)", "code": "MRT(+222)", "len": 8 }, { "name": "Mauritius", "dial_code": "MUS(+230)", "code": "MUS(+230)", "len": 8 }, { "name": "Malawi", "dial_code": "MWI(+265)", "code": "MWI(+265)", "len": 9 }, { "name": "Malaysia", "dial_code": "MYS(+60)", "code": "MYS(+60)", "len": 9 }, { "name": "Mayotte", "dial_code": "MYT(+262)", "code": "MYT(+262)", "len": 9 }, { "name": "Namibia", "dial_code": "NAM(+264)", "code": "NAM(+264)", "len": 9 }, { "name": "New Caledonia", "dial_code": "NCL(+687)", "code": "NCL(+687)", "len": 6 }, { "name": "Niger", "dial_code": "NER(+227)", "code": "NER(+227)", "len": 8 }, { "name": "Nigeria", "dial_code": "NGA(+234)", "code": "NGA(+234)", "len": 10 }, { "name": "Nicaragua", "dial_code": "NIC(+505)", "code": "NIC(+505)", "len": 8 }, { "name": "Niue", "dial_code": "NIU(+683)", "code": "NIU(+683)", "len": 4 }, { "name": "Netherlands", "dial_code": "NLD(+31)", "code": "NLD(+31)", "len": 9 }, { "name": "Norway", "dial_code": "NOR(+47)", "code": "NOR(+47)", "len": 8 }, { "name": "Nepal", "dial_code": "NPL(+977)", "code": "NPL(+977)", "len": 10 }, { "name": "Nauru", "dial_code": "NRU(+674)", "code": "NRU(+674)", "len": 7 }, { "name": "New Zealand", "dial_code": "NZL(+64)", "code": "NZL(+64)", "len": 9 }, { "name": "Oman", "dial_code": "OMN(+968)", "code": "OMN(+968)", "len": 8 }, { "name": "Pakistan", "dial_code": "PAK(+92)", "code": "PAK(+92)", "len": 10 }, { "name": "Panama", "dial_code": "PAN(+507)", "code": "PAN(+507)", "len": 8 }, { "name": "Pitcairn Islands", "dial_code": "PCN(+64)", "code": "PCN(+64)", "len": 6 }, { "name": "Peru", "dial_code": "PER(+51)", "code": "PER(+51)", "len": 9 }, { "name": "Philippines", "dial_code": "PHL(+63)", "code": "PHL(+63)", "len": 10 }, { "name": "Palau", "dial_code": "PLW(+680)", "code": "PLW(+680)", "len": 7 }, { "name": "Papua New Guinea", "dial_code": "PNG(+675)", "code": "PNG(+675)", "len": 8 }, { "name": "Poland", "dial_code": "POL(+48)", "code": "POL(+48)", "len": 9 }, { "name": "North Korea", "dial_code": "PRK(+850)", "code": "PRK(+850)", "len": 10 }, { "name": "Portugal", "dial_code": "PRT(+351)", "code": "PRT(+351)", "len": 9 }, { "name": "Paraguay", "dial_code": "PRY(+595)", "code": "PRY(+595)", "len": 9 }, { "name": "Palestine", "dial_code": "PSE(+970)", "code": "PSE(+970)", "len": 9 }, { "name": "French Polynesia", "dial_code": "PYF(+689)", "code": "PYF(+689)", "len": 6 }, { "name": "Qatar", "dial_code": "QAT(+974)", "code": "QAT(+974)", "len": 8 }, { "name": "Réunion", "dial_code": "REU(+262)", "code": "REU(+262)", "len": 9 }, { "name": "Romania", "dial_code": "ROU(+40)", "code": "ROU(+40)", "len": 10 }, { "name": "Singapore", "dial_code": "SGP(+65)", "code": "SGP(+65)", "len": 8 }, { "name": "Saint Helena", "dial_code": "SHN(+290)", "code": "SHN(+290)", "len": 4 }, { "name": "Svalbard and Jan Mayen", "dial_code": "SJM(+47)", "code": "SJM(+47)", "len": 8 }, { "name": "Solomon Islands", "dial_code": "SLB(+677)", "code": "SLB(+677)", "len": 7 }, { "name": "Sierra Leone", "dial_code": "SLE(+232)", "code": "SLE(+232)", "len": 8 }, { "name": "El Salvador", "dial_code": "SLV(+503)", "code": "SLV(+503)", "len": 8 }, { "name": "San Marino", "dial_code": "SMR(+378)", "code": "SMR(+378)", "len": 10 }, { "name": "Somalia", "dial_code": "SOM(+252)", "code": "SOM(+252)", "len": 8 }, { "name": "Saint Pierre and Miquelon", "dial_code": "SPM(+508)", "code": "SPM(+508)", "len": 6 }, { "name": "Serbia", "dial_code": "SRB(+381)", "code": "SRB(+381)", "len": 9 }, { "name": "South Sudan", "dial_code": "SSD(+211)", "code": "SSD(+211)", "len": 9 }, { "name": "São Tomé and Príncipe", "dial_code": "STP(+239)", "code": "STP(+239)", "len": 7 }, { "name": "Suriname", "dial_code": "SUR(+597)", "code": "SUR(+597)", "len": 7 }, { "name": "Slovakia", "dial_code": "SVK(+421)", "code": "SVK(+421)", "len": 9 }, { "name": "Slovenia", "dial_code": "SVN(+386)", "code": "SVN(+386)", "len": 9 }, { "name": "Sweden", "dial_code": "SWE(+46)", "code": "SWE(+46)", "len": 9 }, { "name": "Eswatini", "dial_code": "SWZ(+268)", "code": "SWZ(+268)", "len": 8 }, { "name": "Seychelles", "dial_code": "SYC(+248)", "code": "SYC(+248)", "len": 7 }, { "name": "Syria", "dial_code": "SYR(+963)", "code": "SYR(+963)", "len": 9 }, { "name": "Chad", "dial_code": "TCD(+235)", "code": "TCD(+235)", "len": 8 }, { "name": "Togo", "dial_code": "TGO(+228)", "code": "TGO(+228)", "len": 8 }, { "name": "Thailand", "dial_code": "THA(+66)", "code": "THA(+66)", "len": 9 }, { "name": "Tajikistan", "dial_code": "TJK(+992)", "code": "TJK(+992)", "len": 9 }, { "name": "Tokelau", "dial_code": "TKL(+690)", "code": "TKL(+690)", "len": 4 }, { "name": "Turkmenistan", "dial_code": "TKM(+993)", "code": "TKM(+993)", "len": 8 }, { "name": "Timor-Leste", "dial_code": "TLS(+670)", "code": "TLS(+670)", "len": 7 }, { "name": "Tonga", "dial_code": "TON(+676)", "code": "TON(+676)", "len": 5 }, { "name": "Tunisia", "dial_code": "TUN(+216)", "code": "TUN(+216)", "len": 8 }, { "name": "Turkey", "dial_code": "TUR(+90)", "code": "TUR(+90)", "len": 10 }, { "name": "Tuvalu", "dial_code": "TUV(+688)", "code": "TUV(+688)", "len": 5 }, { "name": "Taiwan", "dial_code": "TWN(+886)", "code": "TWN(+886)", "len": 9 }, { "name": "Tanzania", "dial_code": "TZA(+255)", "code": "TZA(+255)", "len": 9 }, { "name": "Uganda", "dial_code": "UGA(+256)", "code": "UGA(+256)", "len": 9 }, { "name": "Ukraine", "dial_code": "UKR(+380)", "code": "UKR(+380)", "len": 9 }, { "name": "Uruguay", "dial_code": "URY(+598)", "code": "URY(+598)", "len": 8 }, { "name": "United States", "dial_code": "USA(+1)", "code": "USA(+1)", "len": 10 }, { "name": "Uzbekistan", "dial_code": "UZB(+998)", "code": "UZB(+998)", "len": 9 }, { "name": "Vatican City", "dial_code": "VAT(+379)", "code": "VAT(+379)", "len": 10 }, { "name": "Venezuela", "dial_code": "VEN(+58)", "code": "VEN(+58)", "len": 10 }, { "name": "Vietnam", "dial_code": "VNM(+84)", "code": "VNM(+84)", "len": 9 }, { "name": "Vanuatu", "dial_code": "VUT(+678)", "code": "VUT(+678)", "len": 7 }, { "name": "Wallis and Futuna", "dial_code": "WLF(+681)", "code": "WLF(+681)", "len": 6 }, { "name": "Samoa", "dial_code": "WSM(+685)", "code": "WSM(+685)", "len": 7 }, { "name": "United Arab Emirates", "dial_code": "UAE (+971)", "code": "UAE (+971)", "len": 9 }, { "name": "Kosovo", "dial_code": "XKX(+383)", "code": "XKX(+383)", "len": 9 }, { "name": "Yemen", "dial_code": "YEM(+967)", "code": "YEM(+967)", "len": 9 }, { "name": "South Africa", "dial_code": "ZAF(+27)", "code": "ZAF(+27)", "len": 9 }, { "name": "Zambia", "dial_code": "ZMB(+260)", "code": "ZMB(+260)", "len": 9 }, { "name": "Zimbabwe", "dial_code": "ZWE(+263)", "code": "ZWE(+263)", "len": 9 }];

    }
    @api
    validateFlds(obj) {
        let compCmps = obj.querySelectorAll(".rqd,.ReqField,.ReqDataField, .slds-has-error");
        var isAllValid = true;
        var isPickValid = true;
        var isLkpValid = true;
        compCmps.forEach(compCmp => {
            if (compCmp && compCmp.dataset.class != "read-only") {
                var section = compCmp.closest('.c-section');
                if (section && section.classList.contains('slds-hide')) {
                    compCmp.setCustomValidity("");
                } else if (!obj.isreadonly && compCmp.className && !compCmp.className.includes('slds-hide')) {
                    if (!compCmp.value || compCmp.className.includes('slds-has-error')) {
                        if (!compCmp.value && compCmp.classList.contains('rqd')) { compCmp.setCustomValidity("Value is required"); }
                        if (isAllValid) {
                            compCmp.focus();
                        }
                        isAllValid = false;
                    }
                } else {
                    compCmp.setCustomValidity("");
                }
                compCmp.reportValidity();
            }
        });
        var pickCmps = obj.querySelectorAll('c-dyna-pick-list-values');
        pickCmps.forEach(compCmp => {
            isPickValid = compCmp.validatePCFlds() && isPickValid;
        });
        var lkCmps = obj.querySelectorAll('c-dyna-lookup');
        lkCmps.forEach(compCmp => {
            isLkpValid = compCmp.validateLkFlds() && isLkpValid;
        });
        var multipickCmps = obj.querySelectorAll('c-multi-picklist');
        multipickCmps.forEach(compCmp => {
            isPickValid = compCmp.validateMpFlds() && isPickValid;
        });
        return isAllValid && isPickValid && isLkpValid;
    }


    @api
    validateFldsBK(obj) {
        let compCmps = obj.template.querySelectorAll(".rqd, .slds-has-error");
        var isAllValid = true;
        var isPickValid = true;
        var isLkpValid = true;
        compCmps.forEach(compCmp => {
            if (compCmp) {
                if (!obj.isreadonly && compCmp.className && !compCmp.className.includes('slds-hide')) {
                    if (!compCmp.value || compCmp.className.includes('slds-has-error')) {
                        if (!compCmp.value) { compCmp.setCustomValidity("Value is required"); }
                        if (isAllValid) {
                            compCmp.focus();
                        }
                        isAllValid = false;
                    }
                } else {
                    compCmp.setCustomValidity("");
                }
                compCmp.reportValidity();
            }
        });
        var pickCmps = obj.template.querySelectorAll('c-dyna-pick-list-values');
        pickCmps.forEach(compCmp => {
            isPickValid = compCmp.validatePCFlds() && isPickValid;
        });
        var pickCmps = obj.template.querySelectorAll('c-dyna-lookup');
        pickCmps.forEach(compCmp => {
            isLkpValid = compCmp.validateLkFlds();
        });
        return isAllValid && isPickValid && isLkpValid;
    }
    
   

     dynaCode(event, methodName) {

        var eventVal = {};

        if (event.target.value) {
            eventVal["fldVal"] = event.target.value;
        } else {
            eventVal["fldVal"] = event.target.checked;
        }

        eventVal["fldApi"] = event.target.name;
        eventVal["parObj"] = this;
        eventVal["event"] = event;
        eventVal["params"] = 3; //{"val":3, "tp":"int"};
        //eventVal["objRq"] = this.requestObj;

        return this.exeCode(methodName, eventVal);
    }

     @api
     handleErrors(event) {
        var isRequired = false;
        var methodName = "";
        const req = ['rqd', 'ReqField', 'ReqDataField'];

        for (var i = 0; i < event.target.classList.length; i++) {
            if ( req.includes(event.target.classList[i]) && !event.target.classList.contains('slds-hide') && !event.target.value) {
                isRequired = true;
            } else if (event.target.classList[i].includes("mtd-")) {
                methodName += event.target.classList[i].replace("mtd-", "") + ";";
            }
        }

        if (isRequired) {
            this.hndlErr(event, 'This field is required');
        } else {
            this.hndlErr(event, "", "rme");
        }

        if (methodName) {
            var mName = methodName.split(";");
            var isValid = true;
            for (var i = 0; i < mName.length; i++) {
                if (mName[i]) {
                    isValid = isValid && this.dynaCode(event, mName[i]);
                }
            }
        }

    }

    /*restricts negative amounts */
    @api
    chkngAm(jsonVal, e) {
        if (e.target.value) {
            if (parseFloat(e.target.value) <= 0) {
                this.stErr(e, ' Amount should be greater than zero');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    
    @api
    chkngNeg(jsonVal, e) {
        if (e.target.value) {
            if (parseFloat(e.target.value) < 0) {
                this.stErr(e, ' Amount canot be negative');
                return false;
            }
        }
        this.rmErr(e, '');
        return true;
    }
    //for showing toast message
    @api
    showToastMessage(message, obj) {
        obj.dispatchEvent(
            new ShowToastEvent({
                title: message.title,
                message: message.msg,
                variant: message.variant
            })
        );
        //callBack('');
    };
   
    @api
    getCompRegJSON() {
        return {
            "settings": [
                { "m": "method1", "c": "console.log('')" },
                { "m": "statusChange", "c": "let dfs = JSON.parse(eventVal['curStep']['Status__r']['DynaFields__c']); let deps = []; if (dfs) { for (var d in dfs) { if ( dfs[d] && eventVal['fldVal'] == dfs[d].status) { if (dfs[d].deps) { deps = dfs[d].deps; } break; } } }  if (Array.isArray(deps) && deps.length > 0) { for (var d in deps) { let allSteps = JSON.parse(eventVal['allStps']); let configCode = deps[d].stpDep; for (var st in allSteps) { if (allSteps[st] && allSteps[st].UniqueCode__c === configCode) { if (allSteps[st].StatusCode__c != deps[d].stpCd) { return 'Status cannot be updated. Please complete \"' + allSteps[st].Name + '\" to proceed with the application';} } } } } return '';" },
                { "m": "statusChangeBK", "c": "if(eventVal['fldVal'] && eventVal['fldVal']=='newComp:nmRes:C') {return 'Status cannot be updated to Cancel.'; }" },
                { "m": "updateExp", "c": "let obj = eventVal['obj']; let compCmps = obj.template.querySelectorAll('.rqd'); compCmps.forEach(compCmp => {     if (compCmp.name && compCmp.name == 'Request__r.EPExpiry__c'){if (eventVal['fldVal']) {compCmp.value = obj.xdam2(eventVal['fldVal'], 2);} else {compCmp.value = '';} var event = new Event('change'); compCmp.dispatchEvent(event);}});" },
                { "m": "noFDt", "c": "let obj = eventVal['obj']; obj.ckFdt(eventVal['fldVal'], eventVal['event']);" },
                { "m": "noPDt", "c": "let obj = eventVal['obj']; obj.ckPdt(eventVal['fldVal'], eventVal['event']);" },
                { "m": "upFldVal", "c": "let obj = eventVal['obj']; obj.upFldVal(eventVal, eventVal['event']);" }, 
                { "m": "copyVal", "c": "let obj = eventVal['obj']; obj.copyVal(eventVal, eventVal['event']);" },
                { "m": "isUAEMob", "c": "let obj = eventVal['obj']; obj.isUAEMob(eventVal, eventVal['event']);" },
                { "m": "ckPsExp", "c": "let obj = eventVal['obj']; return obj.ckPsExp(eventVal, eventVal['event']);" },
                { "m": "oArb", "c": "let obj = eventVal['obj']; return obj.oArb(eventVal, eventVal['event']);" },
                { "m": "checkFinYear", "c": "let obj = eventVal['obj']; return obj.checkFinYear(eventVal, eventVal['event']);" },
                { "m": "dtCC", "c": "let obj = eventVal['obj'];  return obj.dtCC(eventVal, eventVal['event']);" },
                { "m": "oDigits", "c": "let obj = eventVal['obj'];  return obj.oDigits(eventVal, eventVal['event']);" },
                { "m": "oAlpha", "c": "let obj = eventVal['obj'];  return obj.oAlpha(eventVal, eventVal['event']);" },
                { "m": "chkLength", "c": "let obj = eventVal['obj'];  return obj.chkLength(eventVal, eventVal['event']);" },
                { "m": "oAlphaNum", "c": "let obj = eventVal['obj'];  return obj.oAlphaNum(eventVal, eventVal['event']);" },
                { "m": "oAlphaNumHip", "c": "let obj = eventVal['obj'];  return obj.oAlphaNumHip(eventVal, eventVal['event']);" },
                { "m": "rSpNumb", "c": "let obj = eventVal['obj'];  return obj.rSpNumb(eventVal, eventVal['event']);" },
                { "m": "chkEmail", "c": "let obj = eventVal['obj'];  return obj.chkEmail(eventVal, eventVal['event']);" },
                { "m": "oSpChars", "c": "let obj = eventVal['obj'];  return obj.oSpChars(eventVal, eventVal['event']);" },
                { "m": "isVal", "c": "let obj = eventVal['obj']; return obj.isVal(eventVal, eventVal['event']);" },
                { "m": "notLessZero", "c": "let obj = eventVal['obj']; return obj.notLessZero(eventVal, eventVal['event']);" },
                { "m": "oAlphaSpc", "c": "let obj = eventVal['obj'];  return obj.oAlphaSpc(eventVal, eventVal['event']);" },
                { "m": "chkAge", "c": "let obj = eventVal['obj'];  return obj.chkAge(eventVal, eventVal['event']);" },
                { "m": "valExpDt", "c": "let obj = eventVal['obj']; return obj.valExpDt(eventVal, eventVal['event']);" },
                { "m": "chkngAm", "c": "let obj = eventVal['obj']; return obj.chkngAm(eventVal, eventVal['event']);" },
                { "m": "chkngNeg", "c": "let obj = eventVal['obj']; return obj.chkngNeg(eventVal, eventVal['event']);" },
                { "m": "noFdtWY", "c": "let obj = eventVal['obj']; obj.ckPdtWY(eventVal['fldVal'], eventVal['event']);" },
                { "m": "isMob", "c": "let obj = eventVal['obj']; obj.isMob(eventVal, eventVal['event']);" },
                { "m": "isMobLoc", "c": "let obj = eventVal['obj']; obj.isMobLoc(eventVal, eventVal['event']);" },
                { "m": "chkEId", "c": "let obj = eventVal['obj']; obj.chkEIdFormat(eventVal, eventVal['event']);" },
                { "m": "postCodeVal", "c": "let obj = eventVal['obj']; return obj.postCodeVal(eventVal, eventVal['event']);" },
                { "m": "swftCodeVal", "c": "let obj = eventVal['obj']; return obj.swftCodeVal(eventVal, eventVal['event']);" },
                { "m": "isVlidMobLen", "c": "let obj = eventVal['obj']; return obj.isVlidMobLen(eventVal, eventVal['event']);" },
                { "m": "formatEID", "c": "let obj = eventVal['obj']; return obj.formatEID(eventVal, eventVal['event']);" },
                

            ]
        };
    }
    
}