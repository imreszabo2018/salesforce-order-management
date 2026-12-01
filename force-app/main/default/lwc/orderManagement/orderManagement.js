import { LightningElement, api, wire } from 'lwc';
import sendConfirmation from '@salesforce/apex/OrderConfirmationService.sendConfirmation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import {
    getRecord,
    getFieldValue,
    notifyRecordUpdateAvailable
} from 'lightning/uiRecordApi';

import STATUS_FIELD from '@salesforce/schema/Order.Status';

export default class OrderManagement extends LightningElement {
    @api recordId;

    isConfirming = false;

    @wire(getRecord, {
        recordId: '$recordId',
        fields: [STATUS_FIELD]
    })
    order;

    get isOrderActivated() {
        return this.order?.data
            ? getFieldValue(this.order.data, STATUS_FIELD) === 'Activated'
            : false;
    }

    get isConfirmButtonDisabled() {
        return this.isConfirming || this.isOrderActivated;
    }

    async handleProductAdded() {
        const orderProducts = this.template.querySelector('c-order-products');

        if (orderProducts) {
            await orderProducts.refresh();
        }
    }

    async handleConfirmOrder() {
        this.isConfirming = true;

        try {
            await sendConfirmation({ orderId: this.recordId });

            await notifyRecordUpdateAvailable([
                { recordId: this.recordId }
            ]);

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Order confirmation sent successfully.',
                    variant: 'success'
                })
            );

            const orderProducts = this.template.querySelector('c-order-products');

            if (orderProducts) {
                await orderProducts.refresh();
            }
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Confirmation failed',
                    message: error.body?.message || error.message,
                    variant: 'error'
                })
            );
        } finally {
            this.isConfirming = false;
        }
    }
}