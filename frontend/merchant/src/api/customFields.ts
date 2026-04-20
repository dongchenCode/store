import api from './index'

export interface CustomField {
  name: string
  type: 'text' | 'number' | 'select'
  required: boolean
  options: string[]
}

export interface CustomFieldsResponse {
  success: boolean
  data: {
    custom_fields: CustomField[]
  }
}

// 获取自定义字段
export const getCustomFields = () => {
  return api.get<CustomFieldsResponse>('/custom_fields')
}

// 更新自定义字段
export const updateCustomFields = (customFields: CustomField[]) => {
  return api.put<CustomFieldsResponse>('/custom_fields', {
    custom_fields: customFields
  })
}
