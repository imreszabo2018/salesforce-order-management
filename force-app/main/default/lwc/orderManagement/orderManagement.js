import {LightningElement, api} from 'lwc';

export default class OrderManagement extends LightningElement {
    @api recordId;

    async handleProductAdded() {
        const orderProducts = this.template.querySelector('c-order-products');

        if (orderProducts) {
            await orderProducts.refresh();
        }
    }
}
