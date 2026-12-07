variable "recovered_instance_id" {
  type = string

}

variable "data_volume_id" {
  type = string
}
removed {
  from = aws_instance.app
  lifecycle {
    destroy = false
  }
}
removed {
  from = aws_volume_attachment.data
  lifecycle {
    destroy = false
  }
}
import {
  to = aws_instance.recovered
  id = var.recovered_instance_id
}
import {
  to = aws_volume_attachment.recovered
  id = format("/dev/sdf:%s:%s", var.data_volume_id, var.recovered_instance_id)
}
