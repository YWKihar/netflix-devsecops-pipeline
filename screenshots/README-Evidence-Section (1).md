## AWS Infrastructure -- Screenshots

The following screenshots document the deployed AWS infrastructure in
the `us-east-1` region.

### 1. Public Subnet

![Public Subnet](1.png)

The screenshot shows the project public subnet, its `10.0.1.0/24` IPv4
CIDR, Availability Zone `us-east-1a`, and its association with the
project VPC and route table.

### 2. Public Route Table

![Public Route Table](2.png)

The screenshot shows the project public route table and its explicit
association with the public subnet. The route destinations are not
visible in this screenshot.

### 3. Internet Gateway

![Internet Gateway](3.png)

The screenshot shows the project's Internet Gateway in the `Attached`
state.

### 4. Security Groups

![Security Groups](4.png)

The screenshot shows the Jenkins, K3s, and Monitoring security groups in
the AWS console. It is a list view, not a detailed view of individual
inbound rules.

### 5. EC2 Instances

![EC2 Instances](5.png)

The screenshot shows the three project EC2 instances---Jenkins, K3s, and
Monitoring---in the `Running` state, each using `t3.small`, with `3/3`
status checks passed at the time of capture.

### 6. VPC

![Project VPC](6.png)

The screenshot shows the project VPC selected in the AWS VPC console.
